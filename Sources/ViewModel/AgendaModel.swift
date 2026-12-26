import EventKit
import Observation

/// Today's meetings and the month on screen.
///
/// Nothing here polls. The calendar is read when macOS says it changed, when the day or
/// the clock changes, and when the popover opens; between those, a single timer waits
/// for the next moment the menu bar item has to look different.
@MainActor
@Observable
final class AgendaModel {

    private(set) var access = CalendarStore.access
    /// Today's, finished ones included.
    private(set) var today: [Meeting] = []
    private(set) var grid: MonthGrid
    private(set) var meetingCounts: [Date: Int] = [:]

    @ObservationIgnored private(set) var indicator = MeetingIndicator.free {
        didSet { if indicator != oldValue { onIndicatorChange?(indicator) } }
    }
    @ObservationIgnored private(set) var calendars: [CalendarSource] = []
    @ObservationIgnored var onIndicatorChange: ((MeetingIndicator) -> Void)?
    @ObservationIgnored let preferences: Preferences

    /// Today's and those just after midnight, which can already be close.
    @ObservationIgnored private var upcoming: [Meeting] = []
    @ObservationIgnored private let source: MeetingSource
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var pendingReload: Task<Void, Never>?
    @ObservationIgnored private var changeTimer: DispatchSourceTimer?

    /// A sync reports many changes in a burst; they are read once.
    private static let reloadDelay = Duration.milliseconds(500)

    var calendar: Calendar { .autoupdatingCurrent }

    init(source: MeetingSource, preferences: Preferences) {
        self.source = source
        self.preferences = preferences
        grid = MonthGrid(containing: .now, calendar: .autoupdatingCurrent)
    }

    func start() {
        let names: [Notification.Name] = [
            .EKEventStoreChanged, .NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange,
        ]
        observers = names.map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.reloadSoon() }
            }
        }
        Task {
            if source.access == .undetermined { await requestAccess() } else { await reload() }
        }
    }

    func requestAccess() async {
        access = await source.requestAccess()
        await reload()
    }

    // MARK: - Reading

    private func reloadSoon() {
        pendingReload?.cancel()
        pendingReload = Task {
            try? await Task.sleep(for: Self.reloadDelay)
            guard !Task.isCancelled else { return }
            await reload()
        }
    }

    func reload() async {
        access = source.access
        guard access == .granted else {
            (today, upcoming, meetingCounts, calendars) = ([], [], [:], [])
            updateIndicator()
            return
        }
        let day = todayInterval
        let reach = day.end.addingTimeInterval(lead)
        let found = await source.meetings(
            in: DateInterval(start: day.start, end: reach), hiding: preferences.hiddenCalendars
        )
        calendars = await source.calendars()
        upcoming = found
        today = found.filter { $0.start < day.end }
        updateIndicator()
        await reloadMonth()
    }

    /// Only while the popover shows it: the menu bar item does not need the month.
    private func reloadMonth() async {
        guard isMonthVisible, access == .granted else { return }
        let shown = grid
        let found = await source.meetings(in: shown.interval, hiding: preferences.hiddenCalendars)
        // The reader may have moved to another month meanwhile.
        guard shown == grid else { return }
        meetingCounts = shown.meetingCounts(found)
    }

    // MARK: - Month

    @ObservationIgnored private var isMonthVisible = false

    func popoverWillOpen() {
        isMonthVisible = true
        show(monthOf: .now)
        Task { await reload() }
    }

    func popoverDidClose() {
        isMonthVisible = false
        meetingCounts = [:]
    }

    func moveMonth(by offset: Int) {
        guard let date = calendar.date(byAdding: .month, value: offset, to: grid.month) else { return }
        show(monthOf: date)
        Task { await reloadMonth() }
    }

    func showCurrentMonth() {
        show(monthOf: .now)
        Task { await reloadMonth() }
    }

    private func show(monthOf date: Date) {
        let next = MonthGrid(containing: date, calendar: calendar)
        guard next != grid else { return }
        grid = next
        meetingCounts = [:]
    }

    // MARK: - Preferences

    func setLeadMinutes(_ minutes: Int) {
        preferences.leadMinutes = minutes
        Task { await reload() }
    }

    func toggleCalendar(_ id: String) {
        var hidden = preferences.hiddenCalendars
        if hidden.remove(id) == nil { hidden.insert(id) }
        preferences.hiddenCalendars = hidden
        Task { await reload() }
    }

    // MARK: - Indicator

    private var lead: TimeInterval { TimeInterval(preferences.leadMinutes) * 60 }

    private var todayInterval: DateInterval {
        calendar.dateInterval(of: .day, for: .now) ?? DateInterval(start: .now, duration: 0)
    }

    private func updateIndicator() {
        let (indicator, nextChange) = MeetingIndicator.evaluate(
            upcoming, at: .now, lead: lead, endOfDay: todayInterval.end
        )
        self.indicator = indicator
        wake(at: nextChange)
    }

    /// One shot, on the wall clock: a deadline that passes while the Mac sleeps fires
    /// when it wakes, which an uptime timer would push back by the length of the nap.
    private func wake(at date: Date?) {
        changeTimer?.cancel()
        changeTimer = nil
        guard let date else { return }
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(wallDeadline: .now() + max(date.timeIntervalSinceNow, 0), leeway: .seconds(1))
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.updateIndicator() }
        }
        changeTimer = timer
        timer.resume()
    }
}
