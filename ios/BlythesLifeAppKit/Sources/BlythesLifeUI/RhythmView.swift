import BlythesLifeCore
import BlythesLifeDesignSystem
import BlythesLifeShared
import SwiftUI

/// PiyoLog-inspired Rhythm workspace supporting Week (7-day vertical 24-hour strip + averages),
/// Month and Year interactive trend charts, Pediatrician Visit Snapshot, Jump to Date calendar sheet,
/// past-day entry logging, and adaptive side-by-side split layout on iPad and unfolded iPhone Duo.
@MainActor
public struct RhythmView: View {
    private struct JumpToDateSnapshot: Equatable, Sendable {
        let initialDate: Date
        let earliestDate: Date?
        let todayDate: Date
        let timeZone: TimeZone
    }

    private struct AddEntrySnapshot: Equatable, Sendable {
        let date: Date
        let subtitle: String
    }

    private static let hourMarkers: [(hour: Int, label: String)] = [
        (0, "12a"),
        (3, "3a"),
        (6, "6a"),
        (9, "9a"),
        (12, "12p"),
        (15, "3p"),
        (18, "6p"),
        (21, "9p")
    ]

    @Environment(\.blTheme) private var theme
    @Environment(\.duoLayout) private var duoLayout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let store: BlythesLifeStore
    private let onEditEvent: (EventDTO) -> Void
    private let onAddEvent: ((BLEventKind, Date) -> Void)?

    @State private var selectedPeriod: RhythmPeriod = .week
    @State private var periodAnchorDate: Date? = nil
    @State private var selectedDayIndex: Int = 6
    @State private var isJumpToDateSheetOpen: Bool = false
    @State private var jumpToDateSnapshot: JumpToDateSnapshot? = nil
    @State private var addEntryDate: Date? = nil
    @State private var addEntrySnapshot: AddEntrySnapshot? = nil

    public init(
        store: BlythesLifeStore,
        onEditEvent: @escaping (EventDTO) -> Void,
        onAddEvent: ((BLEventKind, Date) -> Void)? = nil
    ) {
        self.store = store
        self.onEditEvent = onEditEvent
        self.onAddEvent = onAddEvent
    }

    private var isCurrentPeriod: Bool {
        guard let periodAnchorDate else { return true }
        let cal = store.profileCalendar
        let todayStart = cal.startOfDay(for: store.now)
        let anchorStart = cal.startOfDay(for: periodAnchorDate)
        switch selectedPeriod {
        case .week:
            return anchorStart >= todayStart || cal.isDate(periodAnchorDate, inSameDayAs: store.now)
        case .month:
            let todayComps = cal.dateComponents([.year, .month], from: todayStart)
            let anchorComps = cal.dateComponents([.year, .month], from: anchorStart)
            if let cy = todayComps.year, let cm = todayComps.month,
               let ay = anchorComps.year, let am = anchorComps.month
            {
                return ay > cy || (ay == cy && am >= cm)
            }
            return anchorStart >= todayStart
        case .year:
            return cal.component(.year, from: anchorStart) >= cal.component(.year, from: todayStart)
        }
    }

    private var jumpToDateActionTitle: String {
        switch selectedPeriod {
        case .week: "Show week"
        case .month: "Show month"
        case .year: "Show year"
        }
    }

    public var body: some View {
        let clampedAnchor: Date? = isCurrentPeriod ? nil : periodAnchorDate
        let periodSummary = store.rhythmPeriodSummary(
            period: selectedPeriod,
            anchorDate: clampedAnchor
        )

        let days: [RhythmDaySummary] = selectedPeriod == .week
            ? (clampedAnchor.map { store.rhythmWeekDays(endingOn: $0) } ?? store.rhythmWeekDays)
            : []
        let weekPumped: (oz: Double, ml: Double, count: Int) = selectedPeriod == .week
            ? store.rhythmWeekPumpedSummary(for: days)
            : (oz: 0, ml: 0, count: 0)
        let clampedIndex = days.isEmpty ? 0 : min(max(0, selectedDayIndex), days.count - 1)
        let selectedDay = days.isEmpty ? nil : days[clampedIndex]

        return ZStack {
            HingeSplitContainer(
                padLeadingRatio: selectedPeriod == .week ? 0.56 : 0.50,
                leading: {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            headerView(
                                rangeTitle: periodSummary.rangeTitle,
                                weekPumped: weekPumped,
                                selectedDayDate: selectedDay?.date
                            )
                            .padding(.horizontal, -BLSpacing.screenGutter)

                            if selectedPeriod == .week {
                                legendView
                                rhythmChart(days: days, selectedIndex: clampedIndex, chartHeight: 432)
                            } else {
                                RhythmPeriodSplitLeadingColumn(summary: periodSummary, store: store)
                            }
                        }
                        .padding(.horizontal, BLSpacing.screenGutter)
                        .padding(.bottom, BLSpacing.space6)
                    }
                    .scrollIndicators(.hidden)
                    .background(theme.bgApp)
                },
                trailing: {
                    ScrollView {
                        VStack(alignment: .leading, spacing: BLSpacing.space4) {
                            if selectedPeriod == .week {
                                RhythmWeekAveragesCard(summary: periodSummary, store: store)
                                if let selectedDay {
                                    dayTotalsCard(
                                        day: selectedDay,
                                        showPumpedRow: selectedDay.pumpCount > 0 || weekPumped.count > 0
                                    )
                                    selectedDayEventsSection(day: selectedDay)
                                }
                            } else {
                                RhythmPeriodSplitTrailingColumn(
                                    summary: periodSummary,
                                    unit: store.preferredUnit
                                )
                            }
                        }
                        .padding(.horizontal, BLSpacing.screenGutter)
                        .padding(.top, BLSpacing.space4)
                        .padding(.bottom, BLSpacing.space6)
                    }
                    .scrollIndicators(.hidden)
                    .background(theme.bgApp)
                },
                compact: {
                    VStack(spacing: 0) {
                        headerView(
                            rangeTitle: periodSummary.rangeTitle,
                            weekPumped: weekPumped,
                            selectedDayDate: selectedDay?.date
                        )

                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                if selectedPeriod == .week {
                                    legendView
                                    rhythmChart(days: days, selectedIndex: clampedIndex, chartHeight: 384)
                                    RhythmWeekAveragesCard(summary: periodSummary, store: store)
                                        .padding(.top, BLSpacing.space3)
                                    if let selectedDay {
                                        dayTotalsCard(
                                            day: selectedDay,
                                            showPumpedRow: selectedDay.pumpCount > 0 || weekPumped.count > 0
                                        )
                                        .padding(.top, BLSpacing.space3)
                                        selectedDayEventsSection(day: selectedDay)
                                            .padding(.top, BLSpacing.space3)
                                    }
                                } else {
                                    RhythmPeriodOverviewView(summary: periodSummary, store: store)
                                }
                            }
                            .padding(.horizontal, BLSpacing.screenGutter)
                            .padding(.bottom, BLSpacing.space6)
                        }
                        .scrollIndicators(.hidden)
                    }
                    .background(theme.bgApp)
                }
            )
            .background(theme.bgApp)

            if isJumpToDateSheetOpen, let snapshot = jumpToDateSnapshot {
                JumpToDateSheet(
                    initialDate: snapshot.initialDate,
                    earliestDate: snapshot.earliestDate,
                    todayDate: snapshot.todayDate,
                    timeZone: snapshot.timeZone,
                    actionTitle: jumpToDateActionTitle,
                    onClose: {
                        isJumpToDateSheetOpen = false
                    },
                    onSelectToday: {
                        jumpToToday()
                        isJumpToDateSheetOpen = false
                    },
                    onSelectDate: { targetDate in
                        jumpToDate(targetDate)
                        isJumpToDateSheetOpen = false
                    }
                )
                .zIndex(10)
            }

            if addEntryDate != nil, let snapshot = addEntrySnapshot {
                AddEntryKindSheet(
                    subtitle: snapshot.subtitle,
                    onClose: {
                        addEntryDate = nil
                        addEntrySnapshot = nil
                    },
                    onSelectKind: { kind in
                        let targetDate = snapshot.date
                        addEntryDate = nil
                        addEntrySnapshot = nil
                        onAddEvent?(kind, targetDate)
                    }
                )
                .zIndex(15)
            }
        }
        .background(theme.bgApp)
    }

    // MARK: - Header & Legend

    private func headerView(
        rangeTitle: String,
        weekPumped: (oz: Double, ml: Double, count: Int),
        selectedDayDate: Date?
    ) -> some View {
        let unit = store.preferredUnit
        let dateRangeLabel: String = {
            if selectedPeriod == .week && weekPumped.count > 0 {
                let pumpedWeekText = FormattingHelpers.formatAmount(
                    unit == .oz ? weekPumped.oz : weekPumped.ml,
                    unit: unit
                )
                return "\(rangeTitle) · \(pumpedWeekText) pumped"
            }
            return rangeTitle
        }()
        let periodLower = selectedPeriod.title.lowercased()

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                openJumpToDateSheet(selectedDayDate: selectedDayDate)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: BLSymbol.calendar)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.accentText)
                    Text(dateRangeLabel)
                        .blMicroLabel(color: theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(theme.textTertiary)
                }
                .frame(minHeight: BLHitTarget.min, alignment: .bottomLeading)
                .padding(.bottom, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Jump to date, \(rangeTitle)")

            HStack(alignment: .center, spacing: BLSpacing.space2) {
                Text("Rhythm")
                    .blTextRole(.display)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: BLSpacing.space2)

                HStack(spacing: BLSpacing.space2) {
                    if !isCurrentPeriod {
                        BLButton("Today", variant: .secondary, size: .sm) {
                            jumpToToday()
                        }
                        .frame(minHeight: BLHitTarget.min)
                    }

                    BLIconButton(
                        icon: "chevron.left",
                        label: "Previous \(periodLower)",
                        variant: .outline
                    ) {
                        stepPeriod(by: -1)
                    }

                    BLIconButton(
                        icon: "chevron.right",
                        label: "Next \(periodLower)",
                        variant: .outline
                    ) {
                        stepPeriod(by: 1)
                    }
                    .disabled(isCurrentPeriod)
                }
            }

            BLSegmentedControl(
                options: RhythmPeriod.allCases,
                selection: $selectedPeriod,
                size: .sm,
                isBlock: true
            ) { $0.title }
            .padding(.top, BLSpacing.space3)
        }
        .padding(.horizontal, BLSpacing.screenGutter)
        .padding(.bottom, BLSpacing.space3)
    }

    private var legendView: some View {
        BLFlowLayout(horizontalSpacing: BLSpacing.space3, verticalSpacing: 6) {
            legendItem(label: "Sleep") {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(theme.sleep.solid)
                    .frame(width: 9, height: 9)
            }
            legendItem(label: "Formula") {
                Circle()
                    .fill(theme.feeding.solid)
                    .frame(width: 9, height: 9)
            }
            legendItem(label: "Breast milk") {
                Circle()
                    .fill(theme.bgSurface)
                    .overlay(
                        Circle()
                            .strokeBorder(theme.feeding.solid, lineWidth: 2)
                    )
                    .frame(width: 9, height: 9)
            }
            legendItem(label: "Nursing") {
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(theme.feeding.ink)
                    .frame(width: 5, height: 11)
            }
            legendItem(label: "Pump") {
                Rectangle()
                    .fill(theme.pump.solid)
                    .frame(width: 7, height: 7)
                    .rotationEffect(.degrees(45))
                    .frame(width: 10, height: 10)
            }
            legendItem(label: "Meal") {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(theme.meal.solid)
                    .frame(width: 9, height: 9)
            }
            legendItem(label: "Diaper") {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(theme.diaper.solid)
                    .frame(width: 9, height: 3)
            }
        }
        .padding(.bottom, BLSpacing.space3)
    }

    private func legendItem<Key: View>(label: String, @ViewBuilder key: () -> Key) -> some View {
        HStack(spacing: 5) {
            key()
            Text(label)
                .blTextRole(.caption)
                .foregroundStyle(theme.textSecondary)
        }
    }

    // MARK: - 7-Day Vertical 24-Hour Strip

    private func rhythmChart(
        days: [RhythmDaySummary],
        selectedIndex: Int,
        chartHeight: CGFloat
    ) -> some View {
        let nowMinutes = minutesSinceStartOfDay(store.now)

        return VStack(spacing: 6) {
            // Day selector header row
            HStack(spacing: 4) {
                Color.clear
                    .frame(width: 28, height: BLHitTarget.min)

                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    let isSelected = index == selectedIndex
                    Button {
                        selectedDayIndex = index
                    } label: {
                        VStack(spacing: 2) {
                            Text(day.weekdayInitial)
                                .font(BLFont.ui(size: 11, weight: .semibold))
                                .foregroundStyle(theme.textSecondary)
                            Text("\(day.dayNumber)")
                                .font(BLFont.display(size: 17, weight: .medium, tabularNumerals: true))
                                .foregroundStyle(theme.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: BLHitTarget.min)
                        .background(
                            RoundedRectangle(cornerRadius: BLRadius.sm, style: .continuous)
                                .fill(isSelected ? theme.accentSoft : .clear)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(day.headerLabel)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }

            // Hour labels + 7 vertical 24h columns
            HStack(alignment: .top, spacing: 4) {
                hourAxis(chartHeight: chartHeight)
                    .frame(width: 28, height: chartHeight)

                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    let isSelected = index == selectedIndex
                    Button {
                        selectedDayIndex = index
                    } label: {
                        RhythmDayColumn(
                            day: day,
                            isSelected: isSelected,
                            nowMinutes: day.isToday ? nowMinutes : nil,
                            chartHeight: chartHeight
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(day.headerLabel), \(FormattingHelpers.formatDuration(minutes: day.totalSleepMinutes)) sleep")
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 32)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > 48, abs(dx) > abs(dy) * 1.5 else { return }
                    if dx > 0 {
                        stepPeriod(by: -1)
                    } else if !isCurrentPeriod {
                        stepPeriod(by: 1)
                    }
                }
        )
    }

    private func hourAxis(chartHeight: CGFloat) -> some View {
        let pxPerHour = chartHeight / 24.0
        return ZStack(alignment: .topTrailing) {
            ForEach(Self.hourMarkers, id: \.hour) { marker in
                let y = CGFloat(marker.hour) * pxPerHour
                Text(marker.label)
                    .font(BLFont.ui(size: 10, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textTertiary)
                    .padding(.trailing, 2)
                    .offset(y: marker.hour == 0 ? 0 : y - 5)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    // MARK: - Day Totals & Selected Day Timeline

    private func dayTotalsCard(day: RhythmDaySummary, showPumpedRow: Bool) -> some View {
        let unit = store.preferredUnit
        let milkText = FormattingHelpers.formatAmount(
            unit == .oz ? day.totalBottleOz : day.totalBottleMl,
            unit: unit
        )
        let bottleNoun = day.bottleCount == 1 ? "bottle" : "bottles"
        let nursingDurationText = FormattingHelpers.formatDuration(minutes: day.totalNursingMinutes)
        let nursingSessionNoun = day.nursingCount == 1 ? "session" : "sessions"
        let nursingOnly = day.nursingCount > 0 && day.bottleCount == 0
        let bothBottlesAndNursing = day.nursingCount > 0 && day.bottleCount > 0
        let pumpedText = FormattingHelpers.formatAmount(
            unit == .oz ? day.totalPumpedOz : day.totalPumpedMl,
            unit: unit
        )
        let pumpSessionNoun = day.pumpCount == 1 ? "session" : "sessions"

        return BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space2) {
                HStack {
                    Text(day.headerLabel)
                        .blMicroLabel()
                    Spacer()
                    if day.isToday {
                        Text("So far")
                            .blMicroLabel()
                    }
                }

                HStack(alignment: .top, spacing: BLSpacing.space2) {
                    totalMetric(
                        value: FormattingHelpers.formatDuration(minutes: day.totalSleepMinutes),
                        label: "Sleep"
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if nursingOnly {
                        totalMetric(
                            value: nursingDurationText,
                            label: "\(day.nursingCount) nursing"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        totalMetric(
                            value: milkText,
                            label: "\(day.bottleCount) \(bottleNoun)"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    totalMetric(
                        value: "\(day.diaperCount)",
                        label: "Diapers"
                    )
                    .frame(minWidth: 54, alignment: .leading)

                    totalMetric(
                        value: "\(day.mealCount)",
                        label: "Meals"
                    )
                    .frame(minWidth: 46, alignment: .leading)
                }

                if bothBottlesAndNursing {
                    Rectangle()
                        .fill(theme.borderHairline)
                        .frame(height: BLSpacing.borderWidth)
                        .padding(.top, BLSpacing.space1)

                    HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                        Text("Nursing")
                            .blMicroLabel()
                        Spacer()
                        Text(nursingDurationText)
                            .font(BLFont.display(size: 19, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textPrimary)
                        Text("· \(day.nursingCount) \(nursingSessionNoun)")
                            .blTextRole(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    .padding(.top, 2)
                }

                if showPumpedRow {
                    Rectangle()
                        .fill(theme.borderHairline)
                        .frame(height: BLSpacing.borderWidth)
                        .padding(.top, BLSpacing.space1)

                    HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                        Text("Pumped")
                            .blMicroLabel()
                        Spacer()
                        Text(pumpedText)
                            .font(BLFont.display(size: 19, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textPrimary)
                        Text("· \(day.pumpCount) \(pumpSessionNoun)")
                            .blTextRole(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    private func totalMetric(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(BLFont.display(size: 21, weight: .medium, tabularNumerals: true))
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .blTextRole(.caption)
                .foregroundStyle(theme.textSecondary)
                .lineLimit(2)
        }
    }

    private func selectedDayEventsSection(day: RhythmDaySummary) -> some View {
        let dayEvents = store.events(onDayOf: day.date)
        let noun = dayEvents.count == 1 ? "entry" : "entries"
        let countCaption = dayEvents.isEmpty
            ? "0 entries"
            : "\(dayEvents.count) \(noun) · tap to edit"

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: BLSpacing.space2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(day.headerLabel)
                        .blMicroLabel()
                    Text(countCaption)
                        .blMicroLabel(color: theme.textTertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if onAddEvent != nil {
                    BLButton("Add entry", variant: .secondary, size: .sm, icon: "plus") {
                        openAddEntrySheet(for: day)
                    }
                    .frame(minHeight: BLHitTarget.min)
                }
            }
            .padding(.top, BLSpacing.space2)
            .padding(.bottom, BLSpacing.space2)

            Rectangle()
                .fill(theme.borderHairline)
                .frame(height: BLSpacing.borderWidth)

            if dayEvents.isEmpty {
                VStack(alignment: .leading, spacing: BLSpacing.space3) {
                    Text("No entries logged on this day")
                        .blTextRole(.callout)
                        .foregroundStyle(theme.textSecondary)

                    if onAddEvent != nil {
                        BLButton("Add entry", variant: .secondary, size: .md, icon: "plus") {
                            openAddEntrySheet(for: day)
                        }
                    }
                }
                .padding(.vertical, BLSpacing.space4)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(dayEvents) { event in
                        BLEventRow(
                            kind: event.blEventKind,
                            time: FormattingHelpers.formatClock(
                                store.displayTimestamp(for: event),
                                timeZone: store.profileTimeZone
                            ),
                            title: store.eventTitle(for: event),
                            detail: store.eventDetail(for: event),
                            sourceIcon: event.source.blSourceIcon,
                            showDivider: true
                        ) {
                            onEditEvent(event)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Period Navigation & Helpers

    private func openAddEntrySheet(for day: RhythmDaySummary) {
        let subtitle = day.isToday ? "Today" : day.headerLabel
        addEntrySnapshot = AddEntrySnapshot(date: day.date, subtitle: subtitle)
        addEntryDate = day.date
    }

    private func openJumpToDateSheet(selectedDayDate: Date?) {
        let now = store.now
        let initial = selectedPeriod == .week
            ? (selectedDayDate ?? periodAnchorDate ?? now)
            : (periodAnchorDate ?? now)
        jumpToDateSnapshot = JumpToDateSnapshot(
            initialDate: initial,
            earliestDate: store.earliestEventDate,
            todayDate: now,
            timeZone: store.profileTimeZone
        )
        isJumpToDateSheetOpen = true
    }

    private func jumpToToday() {
        withAnimation(BLMotion.easeOut(duration: BLMotion.fast, reducedMotion: reduceMotion)) {
            periodAnchorDate = nil
            selectedDayIndex = 6
        }
    }

    private func stepPeriod(by delta: Int) {
        let nextAnchor = store.rhythmPeriodAnchorForStepping(
            selectedPeriod,
            from: periodAnchorDate,
            by: delta
        )
        withAnimation(BLMotion.easeOut(duration: BLMotion.fast, reducedMotion: reduceMotion)) {
            periodAnchorDate = nextAnchor
            if selectedPeriod == .week {
                selectedDayIndex = nextAnchor == nil ? 6 : min(max(0, selectedDayIndex), 6)
            }
        }
    }

    private func jumpToDate(_ targetDate: Date) {
        let cal = store.profileCalendar
        let todayStart = cal.startOfDay(for: store.now)
        let chosenDay = min(cal.startOfDay(for: targetDate), todayStart)

        withAnimation(BLMotion.easeOut(duration: BLMotion.fast, reducedMotion: reduceMotion)) {
            switch selectedPeriod {
            case .week:
                let currentWeekStart = cal.date(byAdding: .day, value: -6, to: todayStart) ?? todayStart
                if chosenDay >= currentWeekStart {
                    periodAnchorDate = nil
                    let diff = cal.dateComponents([.day], from: currentWeekStart, to: chosenDay).day ?? 6
                    selectedDayIndex = min(max(0, diff), 6)
                } else {
                    let centeredEnd = min(
                        todayStart,
                        cal.date(byAdding: .day, value: 3, to: chosenDay) ?? chosenDay
                    )
                    periodAnchorDate = (centeredEnd >= todayStart) ? nil : centeredEnd
                    let windowStart = cal.date(byAdding: .day, value: -6, to: centeredEnd) ?? centeredEnd
                    let diff = cal.dateComponents([.day], from: windowStart, to: chosenDay).day ?? 3
                    selectedDayIndex = min(max(0, diff), 6)
                }

            case .month:
                let currentMonth = cal.dateComponents([.year, .month], from: todayStart)
                let chosenMonth = cal.dateComponents([.year, .month], from: chosenDay)
                if currentMonth.year == chosenMonth.year && currentMonth.month == chosenMonth.month {
                    periodAnchorDate = nil
                } else {
                    periodAnchorDate = chosenDay
                }

            case .year:
                let currentYear = cal.component(.year, from: todayStart)
                let chosenYear = cal.component(.year, from: chosenDay)
                if chosenYear >= currentYear {
                    periodAnchorDate = nil
                } else {
                    periodAnchorDate = chosenDay
                }
            }
        }
    }

    private func minutesSinceStartOfDay(_ date: Date) -> Double {
        let start = store.profileCalendar.startOfDay(for: date)
        return max(0, min(1440, date.timeIntervalSince(start) / 60.0))
    }
}

/// Single interactive 24-hour column rendered via SwiftUI `Canvas` for crisp pixel-aligned marks.
private struct RhythmDayColumn: View {
    @Environment(\.blTheme) private var theme

    let day: RhythmDaySummary
    let isSelected: Bool
    let nowMinutes: Double?
    let chartHeight: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BLRadius.xs, style: .continuous)
        Canvas { context, size in
            let pxPerMinute = size.height / 1440.0
            let pxPerThreeHours = size.height / 8.0

            // 1. 3-hour horizontal hairlines
            for step in 1 ..< 8 {
                let y = floor(CGFloat(step) * pxPerThreeHours) + 0.5
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(line, with: .color(theme.borderHairline), lineWidth: 1)
            }

            // 2. Sleep spans
            for span in day.sleepSpans {
                let top = CGFloat(span.startMinute) * pxPerMinute
                let height = max(2, CGFloat(span.durationMinutes) * pxPerMinute)
                let rect = CGRect(x: 0, y: top, width: size.width, height: height)
                context.fill(Path(rect), with: .color(theme.sleep.solid.opacity(0.82)))
            }

            // 3. Bottle marks (formula solid dot, breast milk hollow ring)
            let bottleX = size.width * 0.18
            for mark in day.bottleMarks {
                let y = CGFloat(mark.minute) * pxPerMinute
                let dotRect = CGRect(x: bottleX - 4.5, y: y - 4.5, width: 9, height: 9)
                let circle = Path(ellipseIn: dotRect)
                if mark.isBreastMilk {
                    context.fill(circle, with: .color(theme.bgSurface))
                    context.stroke(circle, with: .color(theme.feeding.solid), lineWidth: 2)
                } else {
                    context.fill(circle, with: .color(theme.feeding.solid))
                }
            }

            // 4. Nursing vertical bars (dedicated lane with paper halo for high contrast on paper & sleep spans)
            let nursingX = size.width * 0.37
            for span in day.nursingSpans {
                let top = CGFloat(span.startMinute) * pxPerMinute
                let height = max(10, CGFloat(span.durationMinutes) * pxPerMinute)
                let barRect = CGRect(x: nursingX - 3, y: top, width: 6, height: height)
                let haloRect = barRect.insetBy(dx: -0.75, dy: -0.75)
                let haloPath = Path(roundedRect: haloRect, cornerRadius: 3.75)
                let barPath = Path(roundedRect: barRect, cornerRadius: 3)

                context.stroke(haloPath, with: .color(theme.bgSurface), lineWidth: 1.5)
                context.fill(barPath, with: .color(theme.feeding.ink))
                if span.isLive {
                    context.stroke(barPath, with: .color(theme.accent), lineWidth: 1.5)
                }
            }

            // 5. Pump diamonds (7×7 rotated square with subtle paper halo)
            let pumpX = size.width * 0.54
            let diamondHalfDiagonal: CGFloat = 3.5 * sqrt(2.0)
            for mark in day.pumpMarks {
                let y = CGFloat(mark.minute) * pxPerMinute
                var diamondPath = Path()
                diamondPath.move(to: CGPoint(x: pumpX, y: y - diamondHalfDiagonal))
                diamondPath.addLine(to: CGPoint(x: pumpX + diamondHalfDiagonal, y: y))
                diamondPath.addLine(to: CGPoint(x: pumpX, y: y + diamondHalfDiagonal))
                diamondPath.addLine(to: CGPoint(x: pumpX - diamondHalfDiagonal, y: y))
                diamondPath.closeSubpath()

                context.stroke(diamondPath, with: .color(theme.bgSurface), lineWidth: 1.5)
                context.fill(diamondPath, with: .color(theme.pump.solid))
                if mark.isLive {
                    context.stroke(diamondPath, with: .color(theme.accent), lineWidth: 1.5)
                }
            }

            // 6. Meal squares
            let mealX = size.width * 0.72
            for minute in day.mealMinutes {
                let y = CGFloat(minute) * pxPerMinute
                let rect = CGRect(x: mealX - 4, y: y - 4, width: 8, height: 8)
                context.fill(
                    Path(roundedRect: rect, cornerRadius: 2),
                    with: .color(theme.meal.solid)
                )
            }

            // 7. Diaper horizontal dashes
            let diaperWidth: CGFloat = min(7, max(5, size.width * 0.13))
            let diaperX = max(0, min(size.width - diaperWidth - 1.5, size.width * 0.90 - diaperWidth / 2))
            for minute in day.diaperMinutes {
                let y = CGFloat(minute) * pxPerMinute
                let rect = CGRect(x: diaperX, y: y - 1.5, width: diaperWidth, height: 3)
                context.fill(
                    Path(roundedRect: rect, cornerRadius: 1.5),
                    with: .color(theme.diaper.solid)
                )
            }

            // 8. Honey "now" horizontal line on Today's column
            if let nowMinutes {
                let y = CGFloat(nowMinutes) * pxPerMinute
                let rect = CGRect(x: 0, y: y - 1, width: size.width, height: 2)
                context.fill(Path(rect), with: .color(theme.accentPressed))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: chartHeight)
        .background(shape.fill(theme.bgSurface))
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                isSelected ? theme.accentBorder : theme.borderHairline,
                lineWidth: isSelected ? 2 : BLSpacing.borderWidth
            )
        )
    }
}

// MARK: - Jump to Date Sheet

/// Graphical calendar sheet isolated from `BlythesLifeStore`'s 1-second clock ticks so
/// month scrolling and date selection stay completely steady.
@MainActor
private struct JumpToDateSheet: View {
    @Environment(\.blTheme) private var theme

    private let lowerBound: Date
    private let upperBound: Date
    private let timeZone: TimeZone
    private let formattedEarliestDate: String?
    private let actionTitle: String
    private let onClose: () -> Void
    private let onSelectToday: () -> Void
    private let onSelectDate: (Date) -> Void

    @State private var selectedDate: Date

    init(
        initialDate: Date,
        earliestDate: Date?,
        todayDate: Date,
        timeZone: TimeZone,
        actionTitle: String,
        onClose: @escaping () -> Void,
        onSelectToday: @escaping () -> Void,
        onSelectDate: @escaping (Date) -> Void
    ) {
        self.timeZone = timeZone
        self.actionTitle = actionTitle
        self.onClose = onClose
        self.onSelectToday = onSelectToday
        self.onSelectDate = onSelectDate

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let todayStart = calendar.startOfDay(for: todayDate)
        let nextDayStart = calendar.date(byAdding: .day, value: 1, to: todayStart)
            ?? todayStart.addingTimeInterval(24 * 3600)
        let endOfToday = max(todayStart, nextDayStart.addingTimeInterval(-1))
        let fiveYearsAgo = calendar.date(byAdding: .year, value: -5, to: todayStart)
            ?? todayStart.addingTimeInterval(-5 * 365 * 24 * 3600)
        let earliestStart = earliestDate.map { calendar.startOfDay(for: $0) }
        let safeLower = min(min(earliestStart ?? todayStart, fiveYearsAgo), todayStart)

        self.lowerBound = safeLower
        self.upperBound = endOfToday
        self.formattedEarliestDate = earliestDate.map {
            Self.formatEarliestDate($0, timeZone: timeZone)
        }

        let initialDayStart = calendar.startOfDay(for: initialDate)
        let initialMidday = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: initialDayStart)
            ?? initialDayStart
        let clampedSelection = min(max(initialMidday, safeLower), endOfToday)
        _selectedDate = State(initialValue: clampedSelection)
    }

    var body: some View {
        BLSheetContainer(
            isPresented: true,
            title: "Jump to date",
            showScrim: true,
            onClose: onClose,
            icon: {
                ZStack {
                    RoundedRectangle(cornerRadius: BLRadius.sm, style: .continuous)
                        .fill(theme.accentSoft)

                    Image(systemName: BLSymbol.calendar)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(theme.accentText)
                }
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
            },
            content: {
                VStack(alignment: .leading, spacing: BLSpacing.space3) {
                    if let formattedEarliestDate {
                        Text("History goes back to \(formattedEarliestDate)")
                            .blTextRole(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }

                    DatePicker(
                        "Select date",
                        selection: $selectedDate,
                        in: lowerBound ... upperBound,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(theme.accent)
                    .environment(\.timeZone, timeZone)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            },
            footer: {
                HStack(spacing: BLSpacing.space2) {
                    BLButton("Today", variant: .secondary, size: .lg) {
                        onSelectToday()
                    }

                    BLButton(actionTitle, variant: .primary, size: .lg, isBlock: true) {
                        onSelectDate(selectedDate)
                    }
                }
            }
        )
    }

    private static func formatEarliestDate(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Add Entry Kind Sheet

/// Clock-isolated kind picker sheet allowing a parent to add any of the 9 daily-care event
/// kinds directly to any selected day in Rhythm.
@MainActor
private struct AddEntryKindSheet: View {
    @Environment(\.blTheme) private var theme

    let subtitle: String
    let onClose: () -> Void
    let onSelectKind: (BLEventKind) -> Void

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: BLSpacing.space2),
        count: 3
    )

    var body: some View {
        BLSheetContainer(
            isPresented: true,
            title: "Add entry",
            showScrim: true,
            onClose: onClose,
            icon: {
                ZStack {
                    RoundedRectangle(cornerRadius: BLRadius.sm, style: .continuous)
                        .fill(theme.accentSoft)

                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.accentText)
                }
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
            },
            content: {
                VStack(alignment: .leading, spacing: BLSpacing.space3) {
                    Text(subtitle)
                        .blMicroLabel(color: theme.textSecondary)

                    LazyVGrid(columns: columns, spacing: BLSpacing.space2) {
                        ForEach(BLEventKind.allCases) { kind in
                            BLQuickTile(
                                kind: kind,
                                label: kind.displayLabel,
                                size: .sm
                            ) {
                                onSelectKind(kind)
                            }
                        }
                    }
                }
            }
        )
    }
}
