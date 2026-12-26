import SwiftUI

/// The popover: the month, then today's meetings.
struct AgendaView: View {
    let model: AgendaModel
    let openCalendar: (Date?) -> Void
    let openLink: (URL) -> Void
    let showMenu: () -> Void

    @Environment(\.georgAccent) private var accent

    static let width: CGFloat = 292

    var body: some View {
        VStack(spacing: 0) {
            MonthView(model: model, openCalendar: { openCalendar($0) })
                .padding(12)
            divider
            today
            divider
            footer
        }
        .frame(width: Self.width)
        .background(Georg.bgElev)
        .font(.georg(GeorgTokens.TextSize.base))
        .foregroundStyle(Georg.text)
        .tint(accent.accent)
    }

    private var divider: some View {
        Rectangle().fill(Georg.border).frame(height: 1)
    }

    @ViewBuilder private var today: some View {
        switch model.access {
        case .granted:
            // Minutes left change on their own while someone looks at them.
            TimelineView(.everyMinute) { context in
                MeetingList(
                    meetings: model.today,
                    // The timeline's date is the start of the minute, or older on the
                    // first pass; a meeting that just began must not look pending.
                    now: max(context.date, .now),
                    openCalendar: { openCalendar(nil) },
                    openLink: openLink
                )
            }
        case .undetermined:
            AccessNotice(
                message: "Georg mcal needs to read your calendars to show your meetings.",
                action: "Allow access",
                perform: { Task { await model.requestAccess() } }
            )
        case .denied:
            AccessNotice(
                message: "Georg mcal cannot see your calendars. Give it full access in System Settings.",
                action: "Open System Settings",
                perform: { openLink(AccessNotice.settings) }
            )
        }
    }

    private var footer: some View {
        HStack {
            IconButton(symbol: "gearshape", label: "Options", action: showMenu)
            Spacer()
            Button { openCalendar(nil) } label: {
                Label("Open Calendar", systemImage: "arrow.up.right.square")
                    .font(.georg(GeorgTokens.TextSize.sm, weight: .medium))
                    .foregroundStyle(Georg.text2)
                    .padding(.horizontal, 8)
                    .frame(height: IconButton.side)
                    .hoverFill()
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }
}

/// Why there are no meetings to show, and the way out.
private struct AccessNotice: View {
    let message: LocalizedStringKey
    let action: LocalizedStringKey
    let perform: () -> Void

    @Environment(\.georgAccent) private var accent

    // swiftlint:disable:next force_unwrapping
    static let settings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(message)
                .foregroundStyle(Georg.text2)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: perform) {
                Text(action)
                    .font(.georg(GeorgTokens.TextSize.sm, weight: .medium))
                    .foregroundStyle(accent.onAccent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(accent.accent, in: .rect(cornerRadius: GeorgTokens.Radius.small))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
    }
}
