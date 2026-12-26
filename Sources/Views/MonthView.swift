import SwiftUI

/// One month. A click on a day opens Calendar there.
struct MonthView: View {
    let model: AgendaModel
    let openCalendar: (Date) -> Void

    private static let columns = Array(
        repeating: GridItem(.flexible(), spacing: 0), count: MonthGrid.daysPerWeek
    )

    var body: some View {
        let calendar = model.calendar
        VStack(spacing: 6) {
            header
            LazyVGrid(columns: Self.columns, spacing: 0) {
                ForEach(Array(MonthGrid.weekdaySymbols(calendar).enumerated()), id: \.offset) { _, symbol in
                    Text(verbatim: symbol.short)
                        .font(.georg(GeorgTokens.TextSize.xs, weight: .medium))
                        .foregroundStyle(Georg.text3)
                        .frame(height: 20)
                        .accessibilityLabel(Text(verbatim: symbol.full))
                }
                ForEach(model.grid.days, id: \.self) { day in
                    DayCell(
                        day: day,
                        number: calendar.component(.day, from: day),
                        isToday: calendar.isDateInToday(day),
                        isInMonth: model.grid.isInMonth(day, calendar: calendar),
                        meetingCount: model.meetingCounts[day] ?? 0,
                        action: { openCalendar(day) }
                    )
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 2) {
            Text(model.grid.month, format: .dateTime.month(.wide).year())
                .font(.georg(GeorgTokens.TextSize.md, weight: .semibold))
                .padding(.leading, 8)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            IconButton(symbol: "chevron.left", label: "Previous month") { model.moveMonth(by: -1) }
                .keyboardShortcut(.leftArrow, modifiers: [])
            IconButton(symbol: "circle", label: "Today") { model.showCurrentMonth() }
                .keyboardShortcut("t", modifiers: [])
            IconButton(symbol: "chevron.right", label: "Next month") { model.moveMonth(by: 1) }
                .keyboardShortcut(.rightArrow, modifiers: [])
        }
    }
}

private struct DayCell: View {
    let day: Date
    let number: Int
    let isToday: Bool
    let isInMonth: Bool
    let meetingCount: Int
    let action: () -> Void

    @Environment(\.georgAccent) private var accent

    private static let height: CGFloat = 32
    private static let dot: CGFloat = 4

    var body: some View {
        Button(action: action) {
            Text(verbatim: "\(number)")
                .font(.georg(GeorgTokens.TextSize.sm, weight: isToday ? .semibold : .regular))
                .monospacedDigit()
                .foregroundStyle(isToday ? accent.onAccent : isInMonth ? Georg.text : Georg.text3)
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .overlay(alignment: .bottom) {
                    if meetingCount > 0 {
                        Circle()
                            .fill(isToday ? accent.onAccent : accent.accent)
                            .frame(width: Self.dot, height: Self.dot)
                            .padding(.bottom, 4)
                    }
                }
                .background {
                    if isToday {
                        RoundedRectangle(cornerRadius: GeorgTokens.Radius.medium).fill(accent.accent)
                    }
                }
                .hoverFill(isEnabled: !isToday)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide).day().month(.wide).year()))
        .accessibilityValue(meetingCount > 0 ? Text("\(meetingCount) meetings") : Text(verbatim: ""))
        .accessibilityHint("Opens this day in Calendar")
        .accessibilityAddTraits(isToday ? .isSelected : [])
    }
}
