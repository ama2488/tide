import SwiftUI

/// The days to lay out for a month: leading blanks for the days before the 1st,
/// then each day. Pure, so it can be tested.
enum MonthGrid {
    static func days(inMonthOf date: Date, calendar: Calendar = .current) -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: date),
              let count = calendar.range(of: .day, in: .month, for: date)?.count else { return [] }
        let first = interval.start
        let weekday = calendar.component(.weekday, from: first)
        let blanks = (weekday - calendar.firstWeekday + 7) % 7
        let days = (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
        return Array(repeating: nil, count: blanks) + days.map { Optional($0) }
    }

    /// Short weekday initials, starting on the calendar's first weekday.
    static func weekdays(calendar: Calendar = .current) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return (0..<7).map { symbols[(start + $0) % 7].lowercased() }
    }
}

/// A hand-drawn month calendar that starts with nothing picked. Future days
/// can't be chosen.
struct PeriodDatePicker: View {
    @Binding var selection: Date?
    var today: Date = Date()

    @State private var shown: Date = Date()
    private let cal = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(monthTitle)
                    .font(TideFont.body(18))
                    .italic()
                    .foregroundStyle(Palette.ink)
                Spacer()
                arrow("chevron.left", enabled: true) { move(-1) }
                arrow("chevron.right", enabled: !isThisMonth) { move(1) }
            }
            .padding(.horizontal, 6)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(MonthGrid.weekdays(calendar: cal).enumerated()), id: \.offset) { _, d in
                    Text(d)
                        .font(TideFont.label(10))
                        .tracking(0.8)
                        .foregroundStyle(Palette.soft)
                        .frame(height: 20)
                }
                ForEach(Array(MonthGrid.days(inMonthOf: shown, calendar: cal).enumerated()), id: \.offset) { _, day in
                    if let day { cell(day) } else { Color.clear.frame(height: 40) }
                }
            }
        }
        .onAppear { shown = selection ?? today }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private var monthTitle: String {
        shown.formatted(.dateTime.month(.wide).year()).lowercased()
    }

    private var isThisMonth: Bool { cal.isDate(shown, equalTo: today, toGranularity: .month) }

    private func move(_ months: Int) {
        guard let next = cal.date(byAdding: .month, value: months, to: shown) else { return }
        withAnimation(.easeInOut(duration: 0.2)) { shown = next }
    }

    private func arrow(_ name: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(Palette.ink.opacity(enabled ? 0.8 : 0.2))
                .frame(width: 40, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func cell(_ day: Date) -> some View {
        let picked = selection.map { cal.isDate($0, inSameDayAs: day) } ?? false
        let isToday = cal.isDate(day, inSameDayAs: today)
        let future = cal.startOfDay(for: day) > cal.startOfDay(for: today)
        let n = cal.component(.day, from: day)
        return Button {
            selection = cal.startOfDay(for: day)
        } label: {
            Text("\(n)")
                .font(TideFont.body(17))
                .foregroundStyle(picked ? Palette.paper : Palette.ink.opacity(future ? 0.25 : 0.9))
                .frame(width: 38, height: 38)
                .background {
                    if picked {
                        WobblyCircle(seed: UInt64(n + 40), wobble: 0.08, closed: true)
                            .fill(Phase.menstrual.color)
                    } else if isToday {
                        WobblyCircle(seed: UInt64(n + 40), wobble: 0.08, closed: true)
                            .stroke(Palette.ink.opacity(0.4), lineWidth: 1)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(future)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
}
