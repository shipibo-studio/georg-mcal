import SwiftUI

/// Today's meetings. Finished ones stay, dimmed, above the next one.
struct MeetingList: View {
    let meetings: [Meeting]
    let now: Date
    let openCalendar: () -> Void
    let openLink: (URL) -> Void

    private static let rowHeight: CGFloat = 46
    private static let maxVisibleRows = 5

    var body: some View {
        if meetings.isEmpty {
            Label("No meetings today", systemImage: "calendar")
                .foregroundStyle(Georg.text2)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
        } else {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(meetings) { meeting in
                            MeetingRow(
                                meeting: meeting,
                                now: now,
                                open: { meeting.calendarLink.map(openLink) ?? openCalendar() },
                                join: openLink
                            )
                            .frame(height: Self.rowHeight)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: Self.rowHeight * CGFloat(min(meetings.count, Self.maxVisibleRows)))
                .onAppear {
                    if let next = meetings.first(where: { !$0.isOver(at: now) }) { scroll.scrollTo(next.id) }
                }
            }
            .padding(6)
        }
    }
}

private struct MeetingRow: View {
    let meeting: Meeting
    let now: Date
    let open: () -> Void
    let join: (URL) -> Void

    private var isOver: Bool { meeting.isOver(at: now) }

    var body: some View {
        HStack(spacing: 4) {
            Button(action: open) {
                HStack(spacing: 8) {
                    Capsule()
                        .fill(Color(nsColor: meeting.calendarColor.nsColor))
                        .frame(width: 3, height: 28)
                        .opacity(isOver ? 0.4 : 1)
                    VStack(alignment: .leading, spacing: 2) {
                        // Someone else's text: shown as it is, never as markup.
                        Text(verbatim: meeting.title)
                            .font(.georg(GeorgTokens.TextSize.base, weight: .medium))
                            .foregroundStyle(isOver ? Georg.text3 : Georg.text)
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            Text(verbatim: hours)
                                .font(.georgMono(GeorgTokens.TextSize.xs))
                                .foregroundStyle(isOver ? Georg.text3 : Georg.text2)
                            status
                                .font(.georg(GeorgTokens.TextSize.xs, weight: .medium))
                        }
                        .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .frame(maxHeight: .infinity)
                .hoverFill()
            }
            .buttonStyle(.plain)
            .help(Text(verbatim: meeting.title))
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens this meeting in Calendar")

            if let call = meeting.videoCall, !isOver {
                JoinButton { join(call) }
            }
        }
    }

    private var hours: String {
        meeting.start < meeting.end
            ? (meeting.start..<meeting.end).formatted(date: .omitted, time: .shortened)
            : meeting.start.formatted(date: .omitted, time: .shortened)
    }

    @ViewBuilder private var status: some View {
        let minutes = Int((meeting.start.timeIntervalSince(now) / 60).rounded(.up))
        if meeting.isUnderway(at: now) {
            Text("Now").foregroundStyle(Georg.danger)
        } else if (1...60).contains(minutes) {
            Text("in \(StatusIcon.shortMinutes(minutes))").foregroundStyle(Georg.warn)
        }
    }
}

private struct JoinButton: View {
    let action: () -> Void

    @Environment(\.georgAccent) private var accent

    var body: some View {
        Button(action: action) {
            Label("Join", systemImage: "video.fill")
                .labelStyle(.titleAndIcon)
                .font(.georg(GeorgTokens.TextSize.xs, weight: .semibold))
                .foregroundStyle(accent.accent)
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(accent.soft, in: .rect(cornerRadius: GeorgTokens.Radius.small))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .fixedSize()
        .padding(.trailing, 4)
        .accessibilityHint("Opens the video call")
    }
}
