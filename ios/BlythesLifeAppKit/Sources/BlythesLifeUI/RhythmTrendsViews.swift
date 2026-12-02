import BlythesLifeCore
import BlythesLifeDesignSystem
import BlythesLifeShared
import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Week Averages Card

/// Compact editorial 7-day averages summary shown in Week mode, with inline disclosure
/// for the full Pediatrician Visit Snapshot and category trend cards.
@MainActor
public struct RhythmWeekAveragesCard: View {
    @Environment(\.blTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let summary: RhythmPeriodSummary
    private let store: BlythesLifeStore

    @State private var isExpanded: Bool = false

    public init(summary: RhythmPeriodSummary, store: BlythesLifeStore) {
        self.summary = summary
        self.store = store
    }

    public var body: some View {
        let unit = store.preferredUnit
        let columns = Array(repeating: GridItem(.flexible(), spacing: BLSpacing.space2), count: 2)

        VStack(alignment: .leading, spacing: BLSpacing.space3) {
            BLCard {
                VStack(alignment: .leading, spacing: BLSpacing.space3) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Week averages")
                            .blMicroLabel()
                        Text(summary.coverageCaption)
                            .blTextRole(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }

                    if summary.loggedDayCount == 0 {
                        Text("No entries logged in this week")
                            .blTextRole(.callout)
                            .foregroundStyle(theme.textSecondary)
                            .padding(.vertical, BLSpacing.space1)
                    } else {
                        LazyVGrid(columns: columns, spacing: BLSpacing.space2) {
                            sleepAverageTile
                            feedingAverageTile(unit: unit)
                            contextualThirdTile(unit: unit)
                            diaperAverageTile
                        }

                        Rectangle()
                            .fill(theme.borderHairline)
                            .frame(height: BLSpacing.borderWidth)

                        Button {
                            withAnimation(
                                BLMotion.easeOut(duration: BLMotion.base, reducedMotion: reduceMotion)
                            ) {
                                isExpanded.toggle()
                            }
                        } label: {
                            HStack(spacing: BLSpacing.space2) {
                                Text(isExpanded ? "Hide details" : "More insights & doctor summary")
                                    .font(BLFont.ui(size: 14, weight: .semibold))
                                    .foregroundStyle(theme.accentText)
                                Spacer()
                                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(theme.accentText)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: BLHitTarget.min)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isExpanded ? "Hide week insights" : "More insights and doctor summary")
                    }
                }
            }

            if isExpanded && summary.loggedDayCount > 0 {
                RhythmPediatricianSnapshotCard(summary: summary, store: store)
                RhythmSleepTrendCard(summary: summary)
                RhythmFeedingTrendCard(summary: summary, unit: unit)
                if summary.pumping.sessionCount > 0 {
                    RhythmPumpingTrendCard(summary: summary, unit: unit)
                }
                RhythmDiaperHealthTrendCard(summary: summary)
            }
        }
    }

    private var sleepAverageTile: some View {
        let sleep = summary.sleep
        let deltaText = sleep.deltaTotalMinutesPerDay
            .flatMap { FormattingHelpers.formatSignedDurationDelta(minutes: $0) }
            .map { "\($0) \(summary.period.comparisonLabel)" }

        return averageTile(
            kind: .sleep,
            label: "Sleep / day",
            value: FormattingHelpers.formatDuration(minutes: sleep.avgTotalMinutesPerDay),
            sub: "Day \(FormattingHelpers.formatDuration(minutes: sleep.avgDayMinutesPerDay)) · Night \(FormattingHelpers.formatDuration(minutes: sleep.avgNightMinutesPerDay))",
            delta: deltaText
        )
    }

    private func feedingAverageTile(unit: VolumeUnit) -> some View {
        let feeding = summary.feeding
        if feeding.bottleCount == 0 && feeding.nursingCount > 0 {
            let sessions = FormattingHelpers.formatNumber(feeding.avgNursingSessionsPerDay, maxFractionDigits: 1)
            let deltaText = feeding.deltaNursingMinutesPerDay
                .flatMap { FormattingHelpers.formatSignedDurationDelta(minutes: $0) }
                .map { "\($0) \(summary.period.comparisonLabel)" }
            return averageTile(
                kind: .nursing,
                label: "Nursing / day",
                value: FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay),
                sub: "\(sessions) sessions / d",
                delta: deltaText
            )
        }

        let bottleVol = RhythmTrendFormat.volume(
            oz: feeding.avgBottleOzPerDay,
            ml: feeding.avgBottleMlPerDay,
            unit: unit
        )
        let subText: String = {
            if feeding.nursingCount > 0 {
                return "Nursing \(FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay))/d"
            }
            let countText = FormattingHelpers.formatNumber(feeding.avgBottlesPerDay, maxFractionDigits: 1)
            return "\(countText) bottles / d"
        }()
        let rawDelta = unit == .oz ? feeding.deltaBottleOzPerDay : feeding.deltaBottleMlPerDay
        let deltaText = rawDelta
            .flatMap { FormattingHelpers.formatSignedAmountDelta($0, unit: unit) }
            .map { "\($0) \(summary.period.comparisonLabel)" }

        return averageTile(
            kind: .feeding,
            label: "Bottles / day",
            value: bottleVol,
            sub: subText,
            delta: deltaText
        )
    }

    private func contextualThirdTile(unit: VolumeUnit) -> some View {
        if summary.pumping.sessionCount > 0 {
            let pump = summary.pumping
            let pumpVol = RhythmTrendFormat.volume(
                oz: pump.avgOzPerDay,
                ml: pump.avgMlPerDay,
                unit: unit
            )
            let sessions = FormattingHelpers.formatNumber(pump.avgSessionsPerDay, maxFractionDigits: 1)
            let rawDelta = unit == .oz ? pump.deltaOzPerDay : pump.deltaMlPerDay
            let deltaText = rawDelta
                .flatMap { FormattingHelpers.formatSignedAmountDelta($0, unit: unit) }
                .map { "\($0) \(summary.period.comparisonLabel)" }
            return averageTile(
                kind: .pump,
                label: "Pumped / day",
                value: pumpVol,
                sub: "\(sessions) sessions / d",
                delta: deltaText
            )
        }

        if summary.feeding.mealCount > 0 {
            let feeding = summary.feeding
            let meals = FormattingHelpers.formatNumber(feeding.avgMealsPerDay, maxFractionDigits: 1)
            let subText: String = {
                if feeding.distinctFoodCount > 0 {
                    let noun = feeding.distinctFoodCount == 1 ? "food" : "foods"
                    return "\(feeding.distinctFoodCount) \(noun) tried"
                }
                return "\(feeding.mealCount) total"
            }()
            let deltaText = feeding.deltaMealsPerDay
                .flatMap { FormattingHelpers.formatSignedCountDelta($0) }
                .map { "\($0) \(summary.period.comparisonLabel)" }
            return averageTile(
                kind: .meal,
                label: "Meals / day",
                value: meals,
                sub: subText,
                delta: deltaText
            )
        }

        if let longest = summary.sleep.avgLongestNightStretchMinutes {
            let subText: String = {
                if let best = summary.sleep.bestNightStretchMinutes {
                    return "Best \(FormattingHelpers.formatDuration(minutes: best))"
                }
                let nightNoun = summary.sleep.trackedNightsCount == 1 ? "night" : "nights"
                return "\(summary.sleep.trackedNightsCount) \(nightNoun)"
            }()
            let deltaText = summary.sleep.deltaLongestStretchMinutes
                .flatMap { FormattingHelpers.formatSignedDurationDelta(minutes: $0) }
                .map { "\($0) \(summary.period.comparisonLabel)" }
            return averageTile(
                kind: .sleep,
                label: "Longest night",
                value: FormattingHelpers.formatDuration(minutes: longest),
                sub: subText,
                delta: deltaText
            )
        }

        return averageTile(
            kind: .meal,
            label: "Meals / day",
            value: "0",
            sub: "None logged",
            delta: nil
        )
    }

    private var diaperAverageTile: some View {
        let diaper = summary.diaper
        let total = FormattingHelpers.formatNumber(diaper.avgTotalPerDay, maxFractionDigits: 1)
        let wet = FormattingHelpers.formatNumber(diaper.avgWetPerDay, maxFractionDigits: 1)
        let dirty = FormattingHelpers.formatNumber(diaper.avgDirtyPerDay, maxFractionDigits: 1)
        let deltaText = diaper.deltaWetPerDay
            .flatMap { FormattingHelpers.formatSignedCountDelta($0) }
            .map { "\($0) wet" }

        return averageTile(
            kind: .diaper,
            label: "Diapers / day",
            value: total,
            sub: "\(wet) wet · \(dirty) dirty",
            delta: deltaText
        )
    }

    private func averageTile(
        kind: BLEventKind,
        label: String,
        value: String,
        sub: String,
        delta: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                BLEventIcon(kind: kind, size: .sm)
                Text(label)
                    .font(BLFont.ui(size: 11, weight: .semibold))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Text(value)
                .font(BLFont.display(size: 21, weight: .medium, tabularNumerals: true))
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(sub)
                .font(BLFont.ui(size: 12, weight: .regular, tabularNumerals: true))
                .foregroundStyle(theme.textSecondary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)

            if let delta, !delta.isEmpty {
                RhythmMetricPill(text: delta, tone: .neutral)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: BLRadius.sm, style: .continuous)
                .fill(theme.bgSunken)
        )
    }
}

// MARK: - Month & Year Period Overview

/// Full Month or Year editorial overview stacking Coverage, Pediatrician Visit Snapshot,
/// and interactive category trend cards.
@MainActor
public struct RhythmPeriodOverviewView: View {
    private let summary: RhythmPeriodSummary
    private let store: BlythesLifeStore

    public init(summary: RhythmPeriodSummary, store: BlythesLifeStore) {
        self.summary = summary
        self.store = store
    }

    public var body: some View {
        let unit = store.preferredUnit

        VStack(alignment: .leading, spacing: BLSpacing.space3) {
            if summary.loggedDayCount == 0 {
                RhythmPeriodEmptyCard(summary: summary)
            } else {
                RhythmPeriodCoverageStrip(summary: summary)
                RhythmPediatricianSnapshotCard(summary: summary, store: store)
                RhythmSleepTrendCard(summary: summary)
                RhythmFeedingTrendCard(summary: summary, unit: unit)
                if summary.pumping.sessionCount > 0 {
                    RhythmPumpingTrendCard(summary: summary, unit: unit)
                }
                RhythmDiaperHealthTrendCard(summary: summary)
            }
        }
    }
}

/// Leading pane stack for Month/Year split layout (iPad & unfolded iPhone Duo).
@MainActor
struct RhythmPeriodSplitLeadingColumn: View {
    let summary: RhythmPeriodSummary
    let store: BlythesLifeStore

    var body: some View {
        VStack(alignment: .leading, spacing: BLSpacing.space3) {
            if summary.loggedDayCount == 0 {
                RhythmPeriodEmptyCard(summary: summary)
            } else {
                RhythmPeriodCoverageStrip(summary: summary)
                RhythmPediatricianSnapshotCard(summary: summary, store: store)
                RhythmSleepTrendCard(summary: summary)
            }
        }
    }
}

/// Trailing pane stack for Month/Year split layout (iPad & unfolded iPhone Duo).
@MainActor
struct RhythmPeriodSplitTrailingColumn: View {
    let summary: RhythmPeriodSummary
    let unit: VolumeUnit

    var body: some View {
        VStack(alignment: .leading, spacing: BLSpacing.space3) {
            if summary.loggedDayCount > 0 {
                RhythmFeedingTrendCard(summary: summary, unit: unit)
                if summary.pumping.sessionCount > 0 {
                    RhythmPumpingTrendCard(summary: summary, unit: unit)
                }
                RhythmDiaperHealthTrendCard(summary: summary)
            }
        }
    }
}

/// Calm empty state card when a Month or Year has zero logged entries.
@MainActor
struct RhythmPeriodEmptyCard: View {
    @Environment(\.blTheme) private var theme

    let summary: RhythmPeriodSummary

    var body: some View {
        BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space2) {
                Text("No entries logged in \(summary.rangeTitle)")
                    .blTextRole(.headline)
                    .foregroundStyle(theme.textPrimary)

                Text("Step back with the arrows or jump to a date with imported history.")
                    .blTextRole(.callout)
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(.vertical, BLSpacing.space1)
        }
    }
}

/// Coverage and comparison context banner displayed above Month & Year trend cards.
@MainActor
struct RhythmPeriodCoverageStrip: View {
    @Environment(\.blTheme) private var theme

    let summary: RhythmPeriodSummary

    private var comparisonContext: String {
        if summary.hasPreviousPeriodData {
            return "Deltas compare \(summary.period.comparisonLabel)"
        }
        return "No prior \(summary.period.title.lowercased()) history to compare"
    }

    var body: some View {
        HStack(alignment: .center, spacing: BLSpacing.space2) {
            VStack(alignment: .leading, spacing: 2) {
                Text(summary.coverageCaption)
                    .font(BLFont.ui(size: 13, weight: .semibold, tabularNumerals: true))
                    .foregroundStyle(theme.textPrimary)
                Text(comparisonContext)
                    .blTextRole(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if summary.period == .year {
                RhythmMetricPill(text: "Monthly avg / day", tone: .neutral)
            }
        }
        .padding(.vertical, BLSpacing.space2)
        .padding(.horizontal, BLSpacing.space3)
        .background(
            RoundedRectangle(cornerRadius: BLRadius.sm, style: .continuous)
                .fill(theme.bgSunken)
        )
    }
}

// MARK: - Pediatrician Visit Snapshot Card

/// Calm 6-row clinical summary with one-tap plain-text clipboard copy for checkups and caregiver handoffs.
@MainActor
public struct RhythmPediatricianSnapshotCard: View {
    @Environment(\.blTheme) private var theme

    private let summary: RhythmPeriodSummary
    private let store: BlythesLifeStore

    @State private var copied: Bool = false
    @State private var copiedResetTask: Task<Void, Never>?

    public init(summary: RhythmPeriodSummary, store: BlythesLifeStore) {
        self.summary = summary
        self.store = store
    }

    public var body: some View {
        let unit = store.preferredUnit
        let rows = buildSnapshotRows(unit: unit)

        BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space3) {
                HStack(alignment: .center, spacing: BLSpacing.space2) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Image(systemName: BLSymbol.document)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(theme.accentText)
                            Text("Pediatrician snapshot")
                                .blMicroLabel()
                        }

                        Text(summary.rangeTitle)
                            .font(BLFont.display(size: 20, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    BLButton(
                        copied ? "Copied" : "Copy",
                        variant: .secondary,
                        size: .sm,
                        icon: copied ? BLSymbol.check : "doc.on.doc"
                    ) {
                        copySnapshot()
                    }
                    .frame(minHeight: BLHitTarget.min)
                }

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 {
                            Rectangle()
                                .fill(theme.borderHairline)
                                .frame(height: BLSpacing.borderWidth)
                        }

                        HStack(alignment: .top, spacing: BLSpacing.space2) {
                            BLEventIcon(kind: row.kind, size: .sm)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                                    Text(row.label)
                                        .font(BLFont.ui(size: 13, weight: .semibold))
                                        .foregroundStyle(theme.textPrimary)
                                    Spacer(minLength: BLSpacing.space1)
                                    Text(row.headline)
                                        .font(BLFont.ui(size: 13, weight: .semibold, tabularNumerals: true))
                                        .foregroundStyle(theme.textPrimary)
                                        .multilineTextAlignment(.trailing)
                                }

                                if let detail = row.detail, !detail.isEmpty {
                                    Text(detail)
                                        .font(BLFont.ui(size: 12, weight: .regular, tabularNumerals: true))
                                        .foregroundStyle(theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.vertical, BLSpacing.space2)
                    }
                }
            }
        }
        .onDisappear {
            copiedResetTask?.cancel()
            copiedResetTask = nil
        }
    }

    private struct SnapshotRow: Identifiable {
        let id: String
        let kind: BLEventKind
        let label: String
        let headline: String
        let detail: String?
    }

    private func buildSnapshotRows(unit: VolumeUnit) -> [SnapshotRow] {
        var rows: [SnapshotRow] = []

        // 1. Sleep
        let sleep = summary.sleep
        var sleepDetailParts: [String] = [
            "Day \(FormattingHelpers.formatDuration(minutes: sleep.avgDayMinutesPerDay)) · Night \(FormattingHelpers.formatDuration(minutes: sleep.avgNightMinutesPerDay))"
        ]
        if let longest = sleep.avgLongestNightStretchMinutes {
            var stretch = "Longest \(FormattingHelpers.formatDuration(minutes: longest))"
            if let best = sleep.bestNightStretchMinutes {
                stretch += " (best \(FormattingHelpers.formatDuration(minutes: best)))"
            }
            sleepDetailParts.append(stretch)
        }
        if let wakings = sleep.avgNightWakingsPerNight {
            let formatted = FormattingHelpers.formatNumber(wakings, maxFractionDigits: 1)
            let noun = abs(wakings - 1.0) < 0.05 ? "waking" : "wakings"
            sleepDetailParts.append("\(formatted) \(noun)/night")
        }
        rows.append(
            SnapshotRow(
                id: "sleep",
                kind: .sleep,
                label: "Sleep",
                headline: "\(FormattingHelpers.formatDuration(minutes: sleep.avgTotalMinutesPerDay))/day",
                detail: sleepDetailParts.joined(separator: " · ")
            )
        )

        // 2. Milk & nursing
        let feeding = summary.feeding
        let milkKind: BLEventKind = (feeding.bottleCount == 0 && feeding.nursingCount > 0) ? .nursing : .feeding
        var milkHeadline = "None logged"
        var milkDetailParts: [String] = []
        if feeding.bottleCount > 0 {
            let vol = RhythmTrendFormat.volume(
                oz: feeding.avgBottleOzPerDay,
                ml: feeding.avgBottleMlPerDay,
                unit: unit
            )
            milkHeadline = "\(vol)/day"
            var splitParts: [String] = []
            if let bm = feeding.breastMilkSharePercent, bm >= 0.5 {
                splitParts.append("\(FormattingHelpers.formatPercent(bm)) breast milk")
            }
            if let formula = feeding.formulaSharePercent, formula >= 0.5 {
                splitParts.append("\(FormattingHelpers.formatPercent(formula)) formula")
            }
            if let mixed = feeding.mixedSharePercent, mixed >= 0.5 {
                splitParts.append("\(FormattingHelpers.formatPercent(mixed)) mixed")
            }
            if !splitParts.isEmpty {
                milkDetailParts.append(splitParts.joined(separator: " · "))
            }
            if feeding.nursingCount > 0 {
                let nursingDur = FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay)
                milkDetailParts.append("Nursing \(nursingDur)/day")
            }
        } else if feeding.nursingCount > 0 {
            milkHeadline = "\(FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay))/day"
            let sess = FormattingHelpers.formatNumber(feeding.avgNursingSessionsPerDay, maxFractionDigits: 1)
            let noun = abs(feeding.avgNursingSessionsPerDay - 1.0) < 0.05 ? "session" : "sessions"
            milkDetailParts.append("\(sess) nursing \(noun)/day")
        }
        rows.append(
            SnapshotRow(
                id: "milk",
                kind: milkKind,
                label: "Milk & nursing",
                headline: milkHeadline,
                detail: milkDetailParts.isEmpty ? nil : milkDetailParts.joined(separator: " · ")
            )
        )

        // 3. Pumping (if > 0)
        if summary.pumping.sessionCount > 0 {
            let pump = summary.pumping
            let vol = RhythmTrendFormat.volume(oz: pump.avgOzPerDay, ml: pump.avgMlPerDay, unit: unit)
            var pumpParts: [String] = [
                "\(FormattingHelpers.formatNumber(pump.avgSessionsPerDay, maxFractionDigits: 1)) sessions/day"
            ]
            if let netOz = pump.netBreastMilkBalanceOzPerDay,
               let netMl = pump.netBreastMilkBalanceMlPerDay
            {
                let value = unit == .oz ? netOz : netMl
                if let signed = FormattingHelpers.formatSignedAmountDelta(value, unit: unit) {
                    pumpParts.append(value > 0 ? "\(signed)/day surplus" : "\(signed)/day from stash")
                } else {
                    pumpParts.append("Balanced with breast milk bottles")
                }
            }
            rows.append(
                SnapshotRow(
                    id: "pumping",
                    kind: .pump,
                    label: "Pumping",
                    headline: "\(vol)/day",
                    detail: pumpParts.joined(separator: " · ")
                )
            )
        }

        // 4. Solids (if > 0)
        if feeding.mealCount > 0 {
            let meals = FormattingHelpers.formatNumber(feeding.avgMealsPerDay, maxFractionDigits: 1)
            let mealNoun = abs(feeding.avgMealsPerDay - 1.0) < 0.05 ? "meal" : "meals"
            var solidParts: [String] = []
            if feeding.distinctFoodCount > 0 {
                let foodNoun = feeding.distinctFoodCount == 1 ? "food" : "foods"
                var text = "\(feeding.distinctFoodCount) distinct \(foodNoun)"
                if !feeding.topFoods.isEmpty {
                    text += " · \(feeding.topFoods.prefix(4).joined(separator: ", "))"
                }
                solidParts.append(text)
            }
            if feeding.reactionNotesCount > 0 {
                let noteNoun = feeding.reactionNotesCount == 1 ? "note" : "notes"
                solidParts.append("\(feeding.reactionNotesCount) reaction \(noteNoun)")
            }
            rows.append(
                SnapshotRow(
                    id: "solids",
                    kind: .meal,
                    label: "Solids",
                    headline: "\(meals) \(mealNoun)/day",
                    detail: solidParts.isEmpty ? nil : solidParts.joined(separator: " · ")
                )
            )
        }

        // 5. Diapers
        let diaper = summary.diaper
        let wet = FormattingHelpers.formatNumber(diaper.avgWetPerDay, maxFractionDigits: 1)
        let dirty = FormattingHelpers.formatNumber(diaper.avgDirtyPerDay, maxFractionDigits: 1)
        var diaperDetailParts: [String] = []
        if let cadence = RhythmTrendFormat.poopCadence(diaper: diaper) {
            diaperDetailParts.append(cadence)
        }
        if let traits = RhythmTrendFormat.poopTraits(diaper: diaper) {
            diaperDetailParts.append("Typically \(traits.lowercased())")
        }
        if diaper.rashCount > 0 {
            let rashNoun = diaper.rashCount == 1 ? "entry" : "entries"
            diaperDetailParts.append("\(diaper.rashCount) rash \(rashNoun)")
        }
        rows.append(
            SnapshotRow(
                id: "diapers",
                kind: .diaper,
                label: "Diapers",
                headline: "\(wet) wet · \(dirty) dirty / day",
                detail: diaperDetailParts.isEmpty ? nil : diaperDetailParts.joined(separator: " · ")
            )
        )

        // 6. Vitamin D & meds (if any logged)
        let health = summary.health
        if health.vitaminDDaysLogged > 0 || health.totalMedicineCount > 0 {
            let dayNoun = summary.loggedDayCount == 1 ? "day" : "days"
            let headline: String = {
                if health.vitaminDDaysLogged > 0 {
                    let pct = FormattingHelpers.formatPercent(health.vitaminDAdherencePercent)
                    return "Vit D · \(health.vitaminDDaysLogged) of \(summary.loggedDayCount) \(dayNoun) (\(pct))"
                }
                let doseNoun = health.totalMedicineCount == 1 ? "dose" : "doses"
                return "\(health.totalMedicineCount) \(doseNoun) logged"
            }()
            let medDetail = health.otherMedications.prefix(3).map { med in
                let doseNoun = med.totalDoses == 1 ? "dose" : "doses"
                return "\(med.name) (\(med.totalDoses) \(doseNoun))"
            }.joined(separator: " · ")
            rows.append(
                SnapshotRow(
                    id: "health",
                    kind: .medicine,
                    label: "Vitamin D & meds",
                    headline: headline,
                    detail: medDetail.isEmpty ? nil : medDetail
                )
            )
        }

        return rows
    }

    private func copySnapshot() {
        let text = summary.pediatricianSnapshotText(
            babyName: store.profile.displayName,
            ageLabel: store.profileAgeLabel,
            unit: store.preferredUnit
        )
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif

        store.showInfoToast("Pediatrician summary copied")
        copied = true
        copiedResetTask?.cancel()
        copiedResetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            copied = false
        }
    }
}

// MARK: - Sleep Trend Card

/// Editorial Sleep averages, interactive Night + Day stacked bar chart, and stretch/rhythm rows.
@MainActor
public struct RhythmSleepTrendCard: View {
    @Environment(\.blTheme) private var theme

    private let summary: RhythmPeriodSummary

    public init(summary: RhythmPeriodSummary) {
        self.summary = summary
    }

    public var body: some View {
        let sleep = summary.sleep
        let deltaText = sleep.deltaTotalMinutesPerDay
            .flatMap { FormattingHelpers.formatSignedDurationDelta(minutes: $0) }
            .map { "\($0) \(summary.period.comparisonLabel)" }

        let chartItems: [RhythmChartBarItem] = summary.trendBuckets.map { bucket in
            let totalStr = FormattingHelpers.formatDuration(minutes: bucket.totalSleepMinutes)
            let nightStr = FormattingHelpers.formatDuration(minutes: bucket.nightSleepMinutes)
            let dayStr = FormattingHelpers.formatDuration(minutes: bucket.napSleepMinutes)
            return RhythmChartBarItem(
                id: bucket.id,
                axisLabel: bucket.axisLabel,
                detailTitle: bucket.detailTitle,
                primaryValue: bucket.nightSleepMinutes,
                secondaryValue: bucket.napSleepMinutes,
                isIncompleteToday: bucket.isIncompleteToday,
                loggedDayCount: bucket.loggedDayCount,
                detailSummary: "\(totalStr) · Night \(nightStr) · Day \(dayStr)",
                accessibilitySummary: "\(bucket.detailTitle), \(totalStr) total sleep, \(nightStr) night, \(dayStr) day"
            )
        }
        let hasSleepBars = chartItems.contains { $0.totalValue > 0 }

        BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space3) {
                RhythmCardHeader(kind: .sleep, title: "Sleep")

                HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                    Text(FormattingHelpers.formatDuration(minutes: sleep.avgTotalMinutesPerDay))
                        .font(BLFont.display(size: 30, weight: .medium, tabularNumerals: true))
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text("/ day")
                        .blTextRole(.callout)
                        .foregroundStyle(theme.textSecondary)

                    Spacer(minLength: BLSpacing.space1)

                    if let deltaText {
                        RhythmMetricPill(text: deltaText, tone: .neutral)
                    }
                }

                if hasSleepBars {
                    RhythmStackedBarChart(
                        items: chartItems,
                        primaryColor: theme.sleep.solid,
                        secondaryColor: theme.sleep.solid.opacity(0.45),
                        averageValue: sleep.avgTotalMinutesPerDay > 0 ? sleep.avgTotalMinutesPerDay : nil,
                        averageLabel: sleep.avgTotalMinutesPerDay > 0
                            ? "avg \(FormattingHelpers.formatDuration(minutes: sleep.avgTotalMinutesPerDay))"
                            : nil,
                        legendItems: [
                            RhythmChartLegendItem(label: "Night", color: theme.sleep.solid),
                            RhythmChartLegendItem(label: "Day naps", color: theme.sleep.solid.opacity(0.45))
                        ]
                    )
                } else {
                    Text("No sleep logged in this period")
                        .blTextRole(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 0) {
                    RhythmDetailMetricRow(
                        label: "Day vs. night",
                        value: "Day \(FormattingHelpers.formatDuration(minutes: sleep.avgDayMinutesPerDay)) · Night \(FormattingHelpers.formatDuration(minutes: sleep.avgNightMinutesPerDay))",
                        detail: sleep.deltaNightMinutesPerDay
                            .flatMap { FormattingHelpers.formatSignedDurationDelta(minutes: $0) }
                            .map { "Night \($0) \(summary.period.comparisonLabel)" },
                        showTopDivider: true
                    )

                    if let avgLongest = sleep.avgLongestNightStretchMinutes {
                        let detailParts: [String] = {
                            var parts: [String] = []
                            if let best = sleep.bestNightStretchMinutes {
                                parts.append("Best \(FormattingHelpers.formatDuration(minutes: best))")
                            }
                            if let deltaStretch = sleep.deltaLongestStretchMinutes,
                               let formatted = FormattingHelpers.formatSignedDurationDelta(minutes: deltaStretch)
                            {
                                parts.append("\(formatted) \(summary.period.comparisonLabel)")
                            }
                            return parts
                        }()
                        RhythmDetailMetricRow(
                            label: "Longest night stretch",
                            value: FormattingHelpers.formatDuration(minutes: avgLongest),
                            detail: detailParts.isEmpty ? nil : detailParts.joined(separator: " · "),
                            showTopDivider: true
                        )
                    }

                    if let wakings = sleep.avgNightWakingsPerNight {
                        let nightNoun = sleep.trackedNightsCount == 1 ? "night" : "nights"
                        RhythmDetailMetricRow(
                            label: "Night wakings",
                            value: "\(FormattingHelpers.formatNumber(wakings, maxFractionDigits: 1)) / night",
                            detail: "\(sleep.trackedNightsCount) tracked \(nightNoun)",
                            showTopDivider: true
                        )
                    }

                    RhythmDetailMetricRow(
                        label: "Naps",
                        value: "\(FormattingHelpers.formatNumber(sleep.avgNapsPerDay, maxFractionDigits: 1)) / day",
                        detail: sleep.avgNapLengthMinutes.map { "Avg \(FormattingHelpers.formatDuration(minutes: $0))" },
                        showTopDivider: true
                    )

                    if sleep.typicalWakeUpMinutes != nil || sleep.typicalBedtimeMinutes != nil {
                        let wakeText = sleep.typicalWakeUpMinutes.map {
                            "Wake \(FormattingHelpers.formatMinutesFromMidnight($0))"
                        }
                        let bedText = sleep.typicalBedtimeMinutes.map {
                            "Bed \(FormattingHelpers.formatMinutesFromMidnight($0))"
                        }
                        let combined = [wakeText, bedText].compactMap { $0 }.joined(separator: " · ")
                        RhythmDetailMetricRow(
                            label: "Typical wake & bed",
                            value: combined,
                            detail: nil,
                            showTopDivider: true
                        )
                    }

                    if let wakeWindow = sleep.avgWakeWindowMinutes {
                        RhythmDetailMetricRow(
                            label: "Avg wake window",
                            value: FormattingHelpers.formatDuration(minutes: wakeWindow),
                            detail: nil,
                            showTopDivider: true
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Feeding Trend Card

/// Editorial Feeding averages with adaptive Bottles / Nursing / Solids trend chart,
/// BM-vs-Formula and Left-vs-Right split bars, feed gap, and solid foods summary.
@MainActor
public struct RhythmFeedingTrendCard: View {
    private enum ChartMode: String, Hashable, CaseIterable {
        case bottles
        case nursing
        case solids

        var title: String {
            switch self {
            case .bottles: "Bottles"
            case .nursing: "Nursing"
            case .solids: "Solids"
            }
        }
    }

    @Environment(\.blTheme) private var theme

    private let summary: RhythmPeriodSummary
    private let unit: VolumeUnit

    @State private var selectedMode: ChartMode = .bottles

    public init(summary: RhythmPeriodSummary, unit: VolumeUnit) {
        self.summary = summary
        self.unit = unit
    }

    private var availableModes: [ChartMode] {
        var modes: [ChartMode] = []
        if summary.feeding.bottleCount > 0 { modes.append(.bottles) }
        if summary.feeding.nursingCount > 0 { modes.append(.nursing) }
        if summary.feeding.mealCount > 0 { modes.append(.solids) }
        return modes
    }

    public var body: some View {
        let feeding = summary.feeding
        let modes = availableModes
        let activeMode: ChartMode = modes.contains(selectedMode) ? selectedMode : (modes.first ?? .bottles)
        let headerKind: BLEventKind = (feeding.bottleCount == 0 && feeding.nursingCount > 0) ? .nursing : .feeding

        BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space3) {
                RhythmCardHeader(kind: headerKind, title: "Feeding")

                if feeding.bottleCount == 0 && feeding.nursingCount == 0 && feeding.mealCount == 0 {
                    Text("No feedings logged in this period")
                        .blTextRole(.callout)
                        .foregroundStyle(theme.textSecondary)
                } else {
                    heroMetrics(feeding: feeding)

                    if modes.count > 1 {
                        BLSegmentedControl(
                            options: modes,
                            selection: Binding(
                                get: { activeMode },
                                set: { selectedMode = $0 }
                            ),
                            size: .sm,
                            isBlock: true
                        ) { $0.title }
                    }

                    feedingChart(mode: activeMode)

                    feedingDetailRows(feeding: feeding)
                }
            }
        }
    }

    @ViewBuilder
    private func heroMetrics(feeding: RhythmFeedingMetrics) -> some View {
        let bottleDelta = (unit == .oz ? feeding.deltaBottleOzPerDay : feeding.deltaBottleMlPerDay)
            .flatMap { FormattingHelpers.formatSignedAmountDelta($0, unit: unit) }
            .map { "\($0) \(summary.period.comparisonLabel)" }
        let nursingDelta = feeding.deltaNursingMinutesPerDay
            .flatMap { FormattingHelpers.formatSignedDurationDelta(minutes: $0) }
            .map { "\($0) \(summary.period.comparisonLabel)" }
        let combinedFeedsText = "\(FormattingHelpers.formatNumber(feeding.avgTotalFeedsPerDay, maxFractionDigits: 1)) feeds / day"

        if feeding.bottleCount > 0 && feeding.nursingCount > 0 {
            VStack(alignment: .leading, spacing: BLSpacing.space2) {
                HStack(alignment: .top, spacing: BLSpacing.space3) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Bottles / day")
                            .blMicroLabel()
                        Text(
                            RhythmTrendFormat.volume(
                                oz: feeding.avgBottleOzPerDay,
                                ml: feeding.avgBottleMlPerDay,
                                unit: unit
                            )
                        )
                        .font(BLFont.display(size: 26, weight: .medium, tabularNumerals: true))
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        if let bottleDelta {
                            RhythmMetricPill(text: bottleDelta, tone: .neutral)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Nursing / day")
                            .blMicroLabel()
                        Text(FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay))
                            .font(BLFont.display(size: 26, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        if let nursingDelta {
                            RhythmMetricPill(text: nursingDelta, tone: .neutral)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("Combined · \(combinedFeedsText)")
                    .font(BLFont.ui(size: 12, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textSecondary)
            }
        } else if feeding.bottleCount > 0 {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                    Text(
                        RhythmTrendFormat.volume(
                            oz: feeding.avgBottleOzPerDay,
                            ml: feeding.avgBottleMlPerDay,
                            unit: unit
                        )
                    )
                    .font(BLFont.display(size: 30, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    Text("/ day")
                        .blTextRole(.callout)
                        .foregroundStyle(theme.textSecondary)

                    Spacer(minLength: BLSpacing.space1)

                    if let bottleDelta {
                        RhythmMetricPill(text: bottleDelta, tone: .neutral)
                    }
                }
                Text(combinedFeedsText)
                    .font(BLFont.ui(size: 12, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textSecondary)
            }
        } else if feeding.nursingCount > 0 {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                    Text(FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay))
                        .font(BLFont.display(size: 30, weight: .medium, tabularNumerals: true))
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text("/ day")
                        .blTextRole(.callout)
                        .foregroundStyle(theme.textSecondary)

                    Spacer(minLength: BLSpacing.space1)

                    if let nursingDelta {
                        RhythmMetricPill(text: nursingDelta, tone: .neutral)
                    }
                }
                Text(combinedFeedsText)
                    .font(BLFont.ui(size: 12, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textSecondary)
            }
        } else {
            let mealsDelta = feeding.deltaMealsPerDay
                .flatMap { FormattingHelpers.formatSignedCountDelta($0) }
                .map { "\($0) \(summary.period.comparisonLabel)" }
            HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                Text(FormattingHelpers.formatNumber(feeding.avgMealsPerDay, maxFractionDigits: 1))
                    .font(BLFont.display(size: 30, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textPrimary)
                Text("meals / day")
                    .blTextRole(.callout)
                    .foregroundStyle(theme.textSecondary)
                Spacer(minLength: BLSpacing.space1)
                if let mealsDelta {
                    RhythmMetricPill(text: mealsDelta, tone: .neutral)
                }
            }
        }
    }

    @ViewBuilder
    private func feedingChart(mode: ChartMode) -> some View {
        switch mode {
        case .bottles:
            let hasMixed = summary.trendBuckets.contains { bucket in
                let total = unit == .oz ? bucket.bottleOz : bucket.bottleMl
                let bm = unit == .oz ? bucket.breastMilkBottleOz : bucket.breastMilkBottleMl
                let formula = unit == .oz ? bucket.formulaBottleOz : bucket.formulaBottleMl
                return (total - bm - formula) > 0.05
            }
            let items: [RhythmChartBarItem] = summary.trendBuckets.map { bucket in
                let total = unit == .oz ? bucket.bottleOz : bucket.bottleMl
                let bm = unit == .oz ? bucket.breastMilkBottleOz : bucket.breastMilkBottleMl
                let formula = unit == .oz ? bucket.formulaBottleOz : bucket.formulaBottleMl
                let mixed = max(0, total - bm - formula)

                let totalText = RhythmTrendFormat.volume(oz: bucket.bottleOz, ml: bucket.bottleMl, unit: unit)
                var parts: [String] = [totalText]
                if bm > 0.05 {
                    parts.append("BM \(RhythmTrendFormat.volume(oz: bucket.breastMilkBottleOz, ml: bucket.breastMilkBottleMl, unit: unit))")
                }
                if formula > 0.05 {
                    parts.append("Formula \(RhythmTrendFormat.volume(oz: bucket.formulaBottleOz, ml: bucket.formulaBottleMl, unit: unit))")
                }
                if mixed > 0.05 {
                    let mixedOz = max(0, bucket.bottleOz - bucket.breastMilkBottleOz - bucket.formulaBottleOz)
                    let mixedMl = max(0, bucket.bottleMl - bucket.breastMilkBottleMl - bucket.formulaBottleMl)
                    parts.append("Mixed \(RhythmTrendFormat.volume(oz: mixedOz, ml: mixedMl, unit: unit))")
                }
                return RhythmChartBarItem(
                    id: bucket.id,
                    axisLabel: bucket.axisLabel,
                    detailTitle: bucket.detailTitle,
                    primaryValue: formula,
                    secondaryValue: bm,
                    tertiaryValue: mixed,
                    isIncompleteToday: bucket.isIncompleteToday,
                    loggedDayCount: bucket.loggedDayCount,
                    detailSummary: parts.joined(separator: " · "),
                    accessibilitySummary: "\(bucket.detailTitle), \(parts.joined(separator: ", "))"
                )
            }

            let avgVal = unit == .oz ? summary.feeding.avgBottleOzPerDay : summary.feeding.avgBottleMlPerDay
            let avgText = RhythmTrendFormat.volume(
                oz: summary.feeding.avgBottleOzPerDay,
                ml: summary.feeding.avgBottleMlPerDay,
                unit: unit
            )
            let legend: [RhythmChartLegendItem] = {
                var items = [
                    RhythmChartLegendItem(label: "Formula", color: theme.feeding.solid),
                    RhythmChartLegendItem(label: "Breast milk", color: theme.feeding.solid.opacity(0.55))
                ]
                if hasMixed {
                    items.append(RhythmChartLegendItem(label: "Mixed", color: theme.feeding.ink.opacity(0.75)))
                }
                return items
            }()

            RhythmStackedBarChart(
                items: items,
                primaryColor: theme.feeding.solid,
                secondaryColor: theme.feeding.solid.opacity(0.55),
                tertiaryColor: hasMixed ? theme.feeding.ink.opacity(0.75) : nil,
                averageValue: avgVal > 0 ? avgVal : nil,
                averageLabel: avgVal > 0 ? "avg \(avgText)" : nil,
                legendItems: legend
            )

        case .nursing:
            let items: [RhythmChartBarItem] = summary.trendBuckets.map { bucket in
                let dur = FormattingHelpers.formatDuration(minutes: bucket.nursingMinutes)
                return RhythmChartBarItem(
                    id: bucket.id,
                    axisLabel: bucket.axisLabel,
                    detailTitle: bucket.detailTitle,
                    primaryValue: bucket.nursingMinutes,
                    isIncompleteToday: bucket.isIncompleteToday,
                    loggedDayCount: bucket.loggedDayCount,
                    detailSummary: "\(dur) nursing",
                    accessibilitySummary: "\(bucket.detailTitle), \(dur) nursing"
                )
            }
            let avgVal = summary.feeding.avgNursingMinutesPerDay
            RhythmStackedBarChart(
                items: items,
                primaryColor: theme.nursing.solid,
                secondaryColor: nil,
                averageValue: avgVal > 0 ? avgVal : nil,
                averageLabel: avgVal > 0 ? "avg \(FormattingHelpers.formatDuration(minutes: avgVal))" : nil,
                legendItems: [
                    RhythmChartLegendItem(label: "Nursing duration", color: theme.nursing.solid)
                ]
            )

        case .solids:
            let items: [RhythmChartBarItem] = summary.trendBuckets.map { bucket in
                let countText = FormattingHelpers.formatNumber(bucket.meals, maxFractionDigits: 1)
                let noun = abs(bucket.meals - 1.0) < 0.05 ? "meal" : "meals"
                return RhythmChartBarItem(
                    id: bucket.id,
                    axisLabel: bucket.axisLabel,
                    detailTitle: bucket.detailTitle,
                    primaryValue: bucket.meals,
                    isIncompleteToday: bucket.isIncompleteToday,
                    loggedDayCount: bucket.loggedDayCount,
                    detailSummary: "\(countText) \(noun)",
                    accessibilitySummary: "\(bucket.detailTitle), \(countText) \(noun)"
                )
            }
            let avgVal = summary.feeding.avgMealsPerDay
            RhythmStackedBarChart(
                items: items,
                primaryColor: theme.meal.solid,
                secondaryColor: nil,
                averageValue: avgVal > 0 ? avgVal : nil,
                averageLabel: avgVal > 0 ? "avg \(FormattingHelpers.formatNumber(avgVal, maxFractionDigits: 1))" : nil,
                legendItems: [
                    RhythmChartLegendItem(label: "Solid meals", color: theme.meal.solid)
                ]
            )
        }
    }

    @ViewBuilder
    private func feedingDetailRows(feeding: RhythmFeedingMetrics) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if feeding.bottleCount > 0 {
                let perBottleText: String? = {
                    guard let oz = feeding.avgBottleSizeOz, let ml = feeding.avgBottleSizeMl else { return nil }
                    return "Avg \(RhythmTrendFormat.volume(oz: oz, ml: ml, unit: unit)) / bottle"
                }()
                RhythmDetailMetricRow(
                    label: "Bottles",
                    value: "\(FormattingHelpers.formatNumber(feeding.avgBottlesPerDay, maxFractionDigits: 1)) / day",
                    detail: perBottleText,
                    showTopDivider: true
                )

                if let bmShare = feeding.breastMilkSharePercent,
                   let formulaShare = feeding.formulaSharePercent
                {
                    let mixedShare = feeding.mixedSharePercent ?? 0
                    let segments: [RhythmSplitSegment] = {
                        var list: [RhythmSplitSegment] = []
                        if bmShare >= 0.5 {
                            list.append(
                                RhythmSplitSegment(
                                    label: "Breast milk \(FormattingHelpers.formatPercent(bmShare))",
                                    fraction: bmShare / 100.0,
                                    color: theme.feeding.solid.opacity(0.55)
                                )
                            )
                        }
                        if formulaShare >= 0.5 {
                            list.append(
                                RhythmSplitSegment(
                                    label: "Formula \(FormattingHelpers.formatPercent(formulaShare))",
                                    fraction: formulaShare / 100.0,
                                    color: theme.feeding.solid
                                )
                            )
                        }
                        if mixedShare >= 0.5 {
                            list.append(
                                RhythmSplitSegment(
                                    label: "Mixed \(FormattingHelpers.formatPercent(mixedShare))",
                                    fraction: mixedShare / 100.0,
                                    color: theme.feeding.ink.opacity(0.75)
                                )
                            )
                        }
                        return list
                    }()
                    if !segments.isEmpty {
                        RhythmSplitBarView(title: "Milk composition", segments: segments)
                            .padding(.top, BLSpacing.space2)
                            .padding(.bottom, BLSpacing.space2)
                    }
                }
            }

            if feeding.nursingCount > 0 {
                let sessionsText = "\(FormattingHelpers.formatNumber(feeding.avgNursingSessionsPerDay, maxFractionDigits: 1)) sessions / d"
                let avgSessionText = feeding.avgNursingSessionMinutes.map {
                    "Avg \(FormattingHelpers.formatDuration(minutes: $0))"
                }
                let detail = [sessionsText, avgSessionText].compactMap { $0 }.joined(separator: " · ")
                RhythmDetailMetricRow(
                    label: "Nursing",
                    value: "\(FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay)) / day",
                    detail: detail,
                    showTopDivider: true
                )

                if let leftPct = feeding.nursingLeftSharePercent,
                   let rightPct = feeding.nursingRightSharePercent
                {
                    RhythmSplitBarView(
                        title: "Side balance",
                        segments: [
                            RhythmSplitSegment(
                                label: "Left \(FormattingHelpers.formatPercent(leftPct))",
                                fraction: leftPct / 100.0,
                                color: theme.nursing.solid
                            ),
                            RhythmSplitSegment(
                                label: "Right \(FormattingHelpers.formatPercent(rightPct))",
                                fraction: rightPct / 100.0,
                                color: theme.nursing.solid.opacity(0.45)
                            )
                        ]
                    )
                    .padding(.top, BLSpacing.space2)
                    .padding(.bottom, BLSpacing.space2)
                }
            }

            if let gap = feeding.avgDaytimeFeedGapMinutes {
                RhythmDetailMetricRow(
                    label: "Daytime feed gap",
                    value: FormattingHelpers.formatDuration(minutes: gap),
                    detail: nil,
                    showTopDivider: true
                )
            }

            if feeding.mealCount > 0 {
                let foodsSub: String? = {
                    guard feeding.distinctFoodCount > 0 else { return nil }
                    let noun = feeding.distinctFoodCount == 1 ? "food" : "foods"
                    return "\(feeding.distinctFoodCount) distinct \(noun)"
                }()
                RhythmDetailMetricRow(
                    label: "Solids",
                    value: "\(FormattingHelpers.formatNumber(feeding.avgMealsPerDay, maxFractionDigits: 1)) meals / day",
                    detail: foodsSub,
                    showTopDivider: true
                )

                if !feeding.topFoods.isEmpty {
                    BLFlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
                        ForEach(feeding.topFoods, id: \.self) { food in
                            Text(food)
                                .font(BLFont.ui(size: 12, weight: .medium))
                                .foregroundStyle(theme.meal.ink)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: BLRadius.xs, style: .continuous)
                                        .fill(theme.meal.tint)
                                )
                        }
                    }
                    .padding(.top, BLSpacing.space1)
                    .padding(.bottom, BLSpacing.space2)
                }

                if feeding.reactionNotesCount > 0 {
                    let entryNoun = feeding.reactionNotesCount == 1 ? "entry" : "entries"
                    HStack(spacing: BLSpacing.space2) {
                        Image(systemName: BLSymbol.warning)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.warn.ink)
                        Text("\(feeding.reactionNotesCount) meal \(entryNoun) noted a possible reaction")
                            .font(BLFont.ui(size: 12, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.warn.ink)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: BLRadius.xs, style: .continuous)
                            .fill(theme.warn.tint)
                    )
                    .padding(.top, BLSpacing.space1)
                }
            }
        }
    }
}

// MARK: - Pumping Trend Card

/// Editorial Pumping averages, net breast-milk stash balance pill, daily/monthly bar chart,
/// Left/Right yield split bar, and 4-window output-by-time-of-day strip.
@MainActor
public struct RhythmPumpingTrendCard: View {
    @Environment(\.blTheme) private var theme

    private let summary: RhythmPeriodSummary
    private let unit: VolumeUnit

    public init(summary: RhythmPeriodSummary, unit: VolumeUnit) {
        self.summary = summary
        self.unit = unit
    }

    public var body: some View {
        let pump = summary.pumping
        let heroVolume = RhythmTrendFormat.volume(oz: pump.avgOzPerDay, ml: pump.avgMlPerDay, unit: unit)
        let rawDelta = unit == .oz ? pump.deltaOzPerDay : pump.deltaMlPerDay
        let deltaText = rawDelta
            .flatMap { FormattingHelpers.formatSignedAmountDelta($0, unit: unit) }
            .map { "\($0) \(summary.period.comparisonLabel)" }

        let subtitleParts: [String] = {
            var parts = ["\(FormattingHelpers.formatNumber(pump.avgSessionsPerDay, maxFractionDigits: 1)) sessions / d"]
            if let perOz = pump.avgPerSessionOz, let perMl = pump.avgPerSessionMl {
                parts.append("Avg \(RhythmTrendFormat.volume(oz: perOz, ml: perMl, unit: unit)) / session")
            }
            if let dur = pump.avgDurationMinutes {
                parts.append(FormattingHelpers.formatDuration(minutes: dur))
            }
            return parts
        }()

        let chartItems: [RhythmChartBarItem] = summary.trendBuckets.map { bucket in
            let val = unit == .oz ? bucket.pumpedOz : bucket.pumpedMl
            let formatted = RhythmTrendFormat.volume(oz: bucket.pumpedOz, ml: bucket.pumpedMl, unit: unit)
            return RhythmChartBarItem(
                id: bucket.id,
                axisLabel: bucket.axisLabel,
                detailTitle: bucket.detailTitle,
                primaryValue: val,
                isIncompleteToday: bucket.isIncompleteToday,
                loggedDayCount: bucket.loggedDayCount,
                detailSummary: "\(formatted) pumped",
                accessibilitySummary: "\(bucket.detailTitle), \(formatted) pumped"
            )
        }
        let avgVal = unit == .oz ? pump.avgOzPerDay : pump.avgMlPerDay

        BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space3) {
                RhythmCardHeader(kind: .pump, title: "Pumping")

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                        Text(heroVolume)
                            .font(BLFont.display(size: 30, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Text("/ day")
                            .blTextRole(.callout)
                            .foregroundStyle(theme.textSecondary)

                        Spacer(minLength: BLSpacing.space1)

                        if let deltaText {
                            RhythmMetricPill(text: deltaText, tone: .neutral)
                        }
                    }

                    Text(subtitleParts.joined(separator: " · "))
                        .font(BLFont.ui(size: 12, weight: .regular, tabularNumerals: true))
                        .foregroundStyle(theme.textSecondary)

                    if let balancePill = netBalancePill(pump: pump) {
                        RhythmMetricPill(text: balancePill.text, tone: balancePill.tone)
                            .padding(.top, 2)
                    }
                }

                if chartItems.contains(where: { $0.totalValue > 0 }) {
                    RhythmStackedBarChart(
                        items: chartItems,
                        primaryColor: theme.pump.solid,
                        secondaryColor: nil,
                        averageValue: avgVal > 0 ? avgVal : nil,
                        averageLabel: avgVal > 0 ? "avg \(heroVolume)" : nil,
                        legendItems: [
                            RhythmChartLegendItem(label: "Pumped volume", color: theme.pump.solid)
                        ]
                    )
                }

                if let leftPct = pump.leftYieldSharePercent,
                   let rightPct = pump.rightYieldSharePercent
                {
                    Rectangle()
                        .fill(theme.borderHairline)
                        .frame(height: BLSpacing.borderWidth)

                    RhythmSplitBarView(
                        title: "Left vs. right yield",
                        segments: [
                            RhythmSplitSegment(
                                label: "Left \(FormattingHelpers.formatPercent(leftPct))",
                                fraction: leftPct / 100.0,
                                color: theme.pump.solid
                            ),
                            RhythmSplitSegment(
                                label: "Right \(FormattingHelpers.formatPercent(rightPct))",
                                fraction: rightPct / 100.0,
                                color: theme.pump.solid.opacity(0.45)
                            )
                        ]
                    )
                }

                if !pump.timeOfDayBuckets.isEmpty {
                    Rectangle()
                        .fill(theme.borderHairline)
                        .frame(height: BLSpacing.borderWidth)

                    timeOfDayStrip(buckets: pump.timeOfDayBuckets)
                }
            }
        }
    }

    private func netBalancePill(pump: RhythmPumpingMetrics) -> (text: String, tone: RhythmMetricPill.Tone)? {
        guard let netOz = pump.netBreastMilkBalanceOzPerDay,
              let netMl = pump.netBreastMilkBalanceMlPerDay
        else {
            return nil
        }
        let value = unit == .oz ? netOz : netMl
        if let signed = FormattingHelpers.formatSignedAmountDelta(value, unit: unit) {
            if value > 0 {
                return ("\(signed)/day surplus", .ok)
            } else {
                return ("\(signed)/day from stash", .warn)
            }
        }
        return ("Balanced with breast milk bottles", .neutral)
    }

    private func timeOfDayStrip(buckets: [RhythmPumpTimeOfDayBucket]) -> some View {
        let maxValue = buckets.map { bucket -> Double in
            let raw = unit == .oz ? bucket.avgOz : bucket.avgMl
            return raw.isFinite ? max(0, raw) : 0
        }.max() ?? 0
        let safeMax = (maxValue.isFinite && maxValue > 0) ? maxValue : 1.0

        return VStack(alignment: .leading, spacing: BLSpacing.space2) {
            Text("Output by time of day")
                .blMicroLabel()

            HStack(alignment: .bottom, spacing: BLSpacing.space2) {
                ForEach(buckets) { bucket in
                    let rawValue = unit == .oz ? bucket.avgOz : bucket.avgMl
                    let value = rawValue.isFinite ? max(0, rawValue) : 0
                    let ratio = value / safeMax
                    let safeRatio = ratio.isFinite ? min(1.0, max(0.0, ratio)) : 0
                    let computedHeight = 44.0 * CGFloat(safeRatio)
                    let barHeight: CGFloat = bucket.sessionCount > 0 && value > 0
                        ? max(4, computedHeight.isFinite ? computedHeight : 4)
                        : 2.0
                    let amountText: String = bucket.sessionCount > 0
                        ? RhythmTrendFormat.volume(oz: bucket.avgOz, ml: bucket.avgMl, unit: unit)
                        : "—"
                    let sessionNoun = bucket.sessionCount == 1 ? "session" : "sessions"

                    VStack(spacing: 4) {
                        Text(amountText)
                            .font(BLFont.ui(size: 12, weight: .semibold, tabularNumerals: true))
                            .foregroundStyle(bucket.sessionCount > 0 ? theme.textPrimary : theme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        ZStack(alignment: .bottom) {
                            Color.clear
                                .frame(height: 46)

                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(bucket.sessionCount > 0 ? theme.pump.solid : theme.borderHairline)
                                .frame(height: barHeight)
                        }

                        Text(bucket.shortRange)
                            .font(BLFont.ui(size: 11, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Text("\(bucket.sessionCount) \(sessionNoun)")
                            .font(BLFont.ui(size: 10, weight: .regular, tabularNumerals: true))
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: BLRadius.sm, style: .continuous)
                            .fill(theme.bgSunken)
                    )
                }
            }
        }
    }
}

// MARK: - Diapers & Health Trend Card

/// Editorial Diapers stacked bar chart (Wet + Dirty), poop cadence & traits, and Vitamin D / care summary.
@MainActor
public struct RhythmDiaperHealthTrendCard: View {
    @Environment(\.blTheme) private var theme

    private let summary: RhythmPeriodSummary

    public init(summary: RhythmPeriodSummary) {
        self.summary = summary
    }

    public var body: some View {
        let diaper = summary.diaper
        let health = summary.health

        let wetDelta = diaper.deltaWetPerDay
            .flatMap { FormattingHelpers.formatSignedCountDelta($0) }
        let dirtyDelta = diaper.deltaDirtyPerDay
            .flatMap { FormattingHelpers.formatSignedCountDelta($0) }

        let chartItems: [RhythmChartBarItem] = summary.trendBuckets.map { bucket in
            let wetText = FormattingHelpers.formatNumber(bucket.wetDiapers, maxFractionDigits: 1)
            let dirtyText = FormattingHelpers.formatNumber(bucket.dirtyDiapers, maxFractionDigits: 1)
            return RhythmChartBarItem(
                id: bucket.id,
                axisLabel: bucket.axisLabel,
                detailTitle: bucket.detailTitle,
                primaryValue: bucket.wetDiapers,
                secondaryValue: bucket.dirtyDiapers,
                isIncompleteToday: bucket.isIncompleteToday,
                loggedDayCount: bucket.loggedDayCount,
                detailSummary: "Wet \(wetText) · Dirty \(dirtyText)",
                accessibilitySummary: "\(bucket.detailTitle), \(wetText) wet, \(dirtyText) dirty diapers"
            )
        }
        let hasDiaperBars = chartItems.contains { $0.totalValue > 0 }
        let stackedAvg = diaper.avgWetPerDay + diaper.avgDirtyPerDay

        BLCard {
            VStack(alignment: .leading, spacing: BLSpacing.space3) {
                RhythmCardHeader(kind: .diaper, title: "Diapers & health")

                HStack(alignment: .top, spacing: BLSpacing.space2) {
                    heroColumn(
                        label: "Wet / day",
                        value: FormattingHelpers.formatNumber(diaper.avgWetPerDay, maxFractionDigits: 1),
                        delta: wetDelta
                    )
                    heroColumn(
                        label: "Dirty / day",
                        value: FormattingHelpers.formatNumber(diaper.avgDirtyPerDay, maxFractionDigits: 1),
                        delta: dirtyDelta
                    )
                    heroColumn(
                        label: "Total / day",
                        value: FormattingHelpers.formatNumber(diaper.avgTotalPerDay, maxFractionDigits: 1),
                        delta: nil
                    )
                }

                if hasDiaperBars {
                    RhythmStackedBarChart(
                        items: chartItems,
                        primaryColor: theme.diaper.solid,
                        secondaryColor: theme.accent,
                        averageValue: stackedAvg > 0 ? stackedAvg : nil,
                        averageLabel: stackedAvg > 0
                            ? "avg \(FormattingHelpers.formatNumber(diaper.avgTotalPerDay, maxFractionDigits: 1))/d"
                            : nil,
                        legendItems: [
                            RhythmChartLegendItem(label: "Wet", color: theme.diaper.solid),
                            RhythmChartLegendItem(label: "Dirty", color: theme.accent)
                        ]
                    )
                } else {
                    Text("No diapers logged in this period")
                        .blTextRole(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 0) {
                    if let cadence = RhythmTrendFormat.poopCadence(diaper: diaper) {
                        RhythmDetailMetricRow(
                            label: "Poop cadence",
                            value: cadence,
                            detail: nil,
                            showTopDivider: true
                        )
                    }

                    if let traits = RhythmTrendFormat.poopTraits(diaper: diaper) {
                        RhythmDetailMetricRow(
                            label: "Common stool",
                            value: traits,
                            detail: nil,
                            showTopDivider: true
                        )
                    }

                    if diaper.rashCount > 0 {
                        let entryNoun = diaper.rashCount == 1 ? "entry" : "entries"
                        RhythmDetailMetricRow(
                            label: "Diaper rash",
                            value: "\(diaper.rashCount) \(entryNoun)",
                            detail: nil,
                            valueColor: theme.warn.ink,
                            showTopDivider: true
                        )
                    }
                }

                if health.vitaminDDaysLogged > 0 || health.totalMedicineCount > 0 || health.bathCount > 0 {
                    healthCareSection(health: health)
                }
            }
        }
    }

    private func heroColumn(label: String, value: String, delta: String?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .blMicroLabel()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Text(value)
                .font(BLFont.display(size: 24, weight: .medium, tabularNumerals: true))
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
            if let delta {
                RhythmMetricPill(text: delta, tone: .neutral)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func healthCareSection(health: RhythmHealthMetrics) -> some View {
        let dayNoun = summary.loggedDayCount == 1 ? "day" : "days"
        let rawAdherence = health.vitaminDAdherencePercent / 100.0
        let adherenceFraction = rawAdherence.isFinite ? min(1.0, max(0.0, rawAdherence)) : 0.0

        return VStack(alignment: .leading, spacing: BLSpacing.space2) {
            Rectangle()
                .fill(theme.borderHairline)
                .frame(height: BLSpacing.borderWidth)

            Text("Vitamin D & care")
                .blMicroLabel()
                .padding(.top, 2)

            if health.vitaminDDaysLogged > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                        Text("Vitamin D")
                            .font(BLFont.ui(size: 14, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text(
                            "\(health.vitaminDDaysLogged) of \(summary.loggedDayCount) \(dayNoun) (\(FormattingHelpers.formatPercent(health.vitaminDAdherencePercent)))"
                        )
                        .font(BLFont.ui(size: 13, weight: .semibold, tabularNumerals: true))
                        .foregroundStyle(theme.textPrimary)
                    }

                    GeometryReader { geo in
                        let width = geo.size.width.isFinite ? max(0, geo.size.width) : 0
                        let fillWidth = width * adherenceFraction
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(theme.bgSunken)
                                .frame(width: width, height: 6)
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(theme.medicine.solid)
                                .frame(width: fillWidth.isFinite ? max(0, fillWidth) : 0, height: 6)
                        }
                    }
                    .frame(height: 6)
                    .accessibilityHidden(true)
                }
            }

            if !health.otherMedications.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(health.otherMedications.enumerated()), id: \.element.id) { index, med in
                        let doseNoun = med.totalDoses == 1 ? "dose" : "doses"
                        let medDayNoun = med.daysLogged == 1 ? "day" : "days"
                        RhythmDetailMetricRow(
                            label: med.name,
                            value: "\(med.totalDoses) \(doseNoun) · \(med.daysLogged) \(medDayNoun)",
                            detail: nil,
                            showTopDivider: index > 0 || health.vitaminDDaysLogged > 0
                        )
                    }
                }
            }

            if health.bathCount > 0 {
                RhythmDetailMetricRow(
                    label: "Baths",
                    value: "\(FormattingHelpers.formatNumber(health.avgBathsPerWeek, maxFractionDigits: 1)) / wk",
                    detail: "\(health.bathCount) total",
                    showTopDivider: health.vitaminDDaysLogged > 0 || !health.otherMedications.isEmpty
                )
            }
        }
    }
}

// MARK: - Reusable Interactive Stacked Bar Chart

public struct RhythmChartLegendItem: Identifiable, Sendable, Equatable {
    public var id: String { label }
    public let label: String
    public let color: Color

    public init(label: String, color: Color) {
        self.label = label
        self.color = color
    }
}

public struct RhythmChartBarItem: Identifiable, Sendable, Equatable {
    public let id: String
    public let axisLabel: String?
    public let detailTitle: String
    public let primaryValue: Double
    public let secondaryValue: Double
    public let tertiaryValue: Double
    public let isIncompleteToday: Bool
    public let loggedDayCount: Int
    public let detailSummary: String
    public let accessibilitySummary: String

    public var totalValue: Double {
        let primary = primaryValue.isFinite ? max(0, primaryValue) : 0
        let secondary = secondaryValue.isFinite ? max(0, secondaryValue) : 0
        let tertiary = tertiaryValue.isFinite ? max(0, tertiaryValue) : 0
        let sum = primary + secondary + tertiary
        return sum.isFinite ? sum : 0
    }

    public init(
        id: String,
        axisLabel: String?,
        detailTitle: String,
        primaryValue: Double,
        secondaryValue: Double = 0,
        tertiaryValue: Double = 0,
        isIncompleteToday: Bool = false,
        loggedDayCount: Int = 1,
        detailSummary: String,
        accessibilitySummary: String
    ) {
        self.id = id
        self.axisLabel = axisLabel
        self.detailTitle = detailTitle
        self.primaryValue = primaryValue
        self.secondaryValue = secondaryValue
        self.tertiaryValue = tertiaryValue
        self.isIncompleteToday = isIncompleteToday
        self.loggedDayCount = loggedDayCount
        self.detailSummary = detailSummary
        self.accessibilitySummary = accessibilitySummary
    }
}

/// Pure SwiftUI interactive stacked vertical bar chart tailored for Week (7), Month (28–31),
/// and Year (12) rhythm buckets with average reference line and tap-to-inspect readout.
@MainActor
public struct RhythmStackedBarChart: View {
    @Environment(\.blTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let items: [RhythmChartBarItem]
    private let primaryColor: Color
    private let secondaryColor: Color?
    private let tertiaryColor: Color?
    private let averageValue: Double?
    private let averageLabel: String?
    private let legendItems: [RhythmChartLegendItem]
    private let chartHeight: CGFloat

    @State private var selectedBarID: String?

    public init(
        items: [RhythmChartBarItem],
        primaryColor: Color,
        secondaryColor: Color? = nil,
        tertiaryColor: Color? = nil,
        averageValue: Double? = nil,
        averageLabel: String? = nil,
        legendItems: [RhythmChartLegendItem] = [],
        chartHeight: CGFloat = 128
    ) {
        self.items = items
        self.primaryColor = primaryColor
        self.secondaryColor = secondaryColor
        self.tertiaryColor = tertiaryColor
        self.averageValue = averageValue
        self.averageLabel = averageLabel
        self.legendItems = legendItems
        self.chartHeight = chartHeight.isFinite ? max(24, chartHeight) : 128
    }

    private static func sanitizedNonNegative(_ value: Double) -> Double {
        value.isFinite ? max(0, value) : 0
    }

    private static func sanitizedDimension(_ value: CGFloat) -> CGFloat {
        value.isFinite ? max(0, value) : 0
    }

    private var barSpacing: CGFloat {
        items.count <= 12 ? 6 : 2
    }

    private var topCornerRadius: CGFloat {
        items.count <= 12 ? 4 : 2.5
    }

    private var scaleMax: Double {
        let maxBar = items.map { Self.sanitizedNonNegative($0.totalValue) }.max() ?? 0
        let sanitizedAvg = averageValue.map(Self.sanitizedNonNegative) ?? 0
        let maxCandidate = max(maxBar, sanitizedAvg)
        guard maxCandidate.isFinite && maxCandidate > 0 else { return 1.0 }
        let padded = maxCandidate * 1.14
        return padded.isFinite ? padded : maxCandidate
    }

    private var selectedItem: RhythmChartBarItem? {
        guard let selectedBarID else { return nil }
        return items.first(where: { $0.id == selectedBarID })
    }

    public var body: some View {
        let bucketSignature = "\(items.first?.id ?? "")|\(items.last?.id ?? "")|\(items.count)"

        VStack(alignment: .leading, spacing: BLSpacing.space2) {
            readoutHeader

            VStack(spacing: 4) {
                GeometryReader { geo in
                    let safeGeoWidth = Self.sanitizedDimension(geo.size.width)
                    let safeGeoHeight = Self.sanitizedDimension(geo.size.height)
                    let plotHeight = max(24, safeGeoHeight)
                    let maxScale = scaleMax

                    ZStack(alignment: .bottom) {
                        // Baseline hairline
                        Rectangle()
                            .fill(theme.borderHairline)
                            .frame(height: BLSpacing.borderWidth)

                        // Average reference line
                        if let rawAvg = averageValue {
                            let avg = Self.sanitizedNonNegative(rawAvg)
                            if avg > 0 {
                                let rawRatio = avg / maxScale
                                let ratio = rawRatio.isFinite ? min(1.0, max(0.0, rawRatio)) : 0
                                let yFromTop = Self.sanitizedDimension(plotHeight * (1.0 - CGFloat(ratio)))

                                averageReferenceOverlay(
                                    width: safeGeoWidth,
                                    yFromTop: yFromTop,
                                    label: averageLabel ?? "avg"
                                )
                                .frame(width: safeGeoWidth, height: plotHeight, alignment: .topLeading)
                                .allowsHitTesting(false)
                            }
                        }

                        // Vertical stacked bars
                        HStack(alignment: .bottom, spacing: barSpacing) {
                            ForEach(items) { item in
                                barColumn(item: item, plotHeight: plotHeight, maxScale: maxScale)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    }
                }
                .frame(height: chartHeight)

                axisLabelsRow
            }
        }
        .onChange(of: bucketSignature) { _, _ in
            selectedBarID = nil
        }
    }

    @ViewBuilder
    private var readoutHeader: some View {
        if let selected = selectedItem {
            HStack(alignment: .center, spacing: BLSpacing.space2) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(selected.detailTitle)
                        .font(BLFont.ui(size: 12, weight: .semibold))
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)

                    Text(
                        selected.totalValue <= 0 && selected.loggedDayCount == 0
                            ? "No entries logged"
                            : selected.detailSummary + (selected.isIncompleteToday ? " · today so far" : "")
                    )
                    .font(BLFont.ui(size: 12, weight: .medium, tabularNumerals: true))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    withAnimation(BLMotion.easeOut(duration: BLMotion.fast, reducedMotion: reduceMotion)) {
                        selectedBarID = nil
                    }
                } label: {
                    Image(systemName: BLSymbol.close)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                        .frame(width: BLHitTarget.min, height: BLHitTarget.min)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear selected bar")
            }
            .padding(.leading, 10)
            .padding(.trailing, 2)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: BLRadius.xs, style: .continuous)
                    .fill(theme.bgSunken)
            )
        } else {
            HStack(alignment: .center, spacing: BLSpacing.space2) {
                if !legendItems.isEmpty {
                    BLFlowLayout(horizontalSpacing: 10, verticalSpacing: 4) {
                        ForEach(legendItems) { entry in
                            HStack(spacing: 5) {
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .fill(entry.color)
                                    .frame(width: 8, height: 8)
                                Text(entry.label)
                                    .font(BLFont.ui(size: 11, weight: .medium))
                                    .foregroundStyle(theme.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Spacer()
                }

                Text("Tap bar for detail")
                    .font(BLFont.ui(size: 11, weight: .regular))
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
            .frame(minHeight: 22)
        }
    }

    private func averageReferenceOverlay(width: CGFloat, yFromTop: CGFloat, label: String) -> some View {
        let safeWidth = Self.sanitizedDimension(width)
        let maxY = max(12, Self.sanitizedDimension(chartHeight) - 4)
        let clampedY = min(max(12, Self.sanitizedDimension(yFromTop)), maxY)
        return ZStack(alignment: .topTrailing) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: clampedY))
                path.addLine(to: CGPoint(x: safeWidth, y: clampedY))
            }
            .stroke(
                theme.textTertiary.opacity(0.6),
                style: StrokeStyle(lineWidth: 1, dash: [3, 3])
            )

            Text(label)
                .font(BLFont.ui(size: 10, weight: .medium, tabularNumerals: true))
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(theme.bgSurface.opacity(0.9))
                )
                .offset(y: max(0, clampedY - 14))
        }
    }

    private func barColumn(
        item: RhythmChartBarItem,
        plotHeight: CGFloat,
        maxScale: Double
    ) -> some View {
        let isSelected = selectedBarID == item.id
        let isDimmed = selectedBarID != nil && !isSelected
        let primary = Self.sanitizedNonNegative(item.primaryValue)
        let secondary = Self.sanitizedNonNegative(item.secondaryValue)
        let tertiary = Self.sanitizedNonNegative(item.tertiaryValue)
        let rawTotal = primary + secondary + tertiary
        let total = rawTotal.isFinite ? rawTotal : 0
        let safeMaxScale = (maxScale.isFinite && maxScale > 0) ? maxScale : 1.0
        let safePlotHeight = Self.sanitizedDimension(plotHeight)
        let rawRatio = total / safeMaxScale
        let safeRatio = rawRatio.isFinite ? min(1.0, max(0.0, rawRatio)) : 0
        let rawBarHeight = safePlotHeight * CGFloat(safeRatio)
        let barHeight: CGFloat = total > 0
            ? min(safePlotHeight, max(3, Self.sanitizedDimension(rawBarHeight)))
            : 0
        let barShape = UnevenRoundedRectangle(
            topLeadingRadius: topCornerRadius,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: topCornerRadius,
            style: .continuous
        )

        return Button {
            withAnimation(BLMotion.easeOut(duration: BLMotion.fast, reducedMotion: reduceMotion)) {
                selectedBarID = isSelected ? nil : item.id
            }
        } label: {
            ZStack(alignment: .bottom) {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if total > 0 && barHeight > 0 {
                    let safeTotal = max(total, 0.0001)
                    let rawPrimaryHeight = barHeight * CGFloat(primary / safeTotal)
                    let primaryHeight = min(barHeight, Self.sanitizedDimension(rawPrimaryHeight))
                    let remainingAfterPrimary = max(0, barHeight - primaryHeight)
                    let rawSecondaryHeight = barHeight * CGFloat(secondary / safeTotal)
                    let secondaryHeight = min(remainingAfterPrimary, Self.sanitizedDimension(rawSecondaryHeight))
                    let tertiaryHeight = Self.sanitizedDimension(barHeight - primaryHeight - secondaryHeight)

                    VStack(spacing: 0) {
                        if tertiaryHeight > 0.01, let tertiaryColor {
                            Rectangle()
                                .fill(tertiaryColor)
                                .frame(height: tertiaryHeight)
                        }
                        if secondaryHeight > 0.01, let secondaryColor {
                            Rectangle()
                                .fill(secondaryColor)
                                .frame(height: secondaryHeight)
                        }
                        if primaryHeight > 0.01 {
                            Rectangle()
                                .fill(primaryColor)
                                .frame(height: primaryHeight)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight, alignment: .bottom)
                    .clipShape(barShape)
                    .opacity(item.isIncompleteToday ? (isSelected ? 0.72 : 0.45) : (isDimmed ? 0.34 : 1.0))
                    .overlay {
                        if item.isIncompleteToday {
                            barShape
                                .stroke(
                                    primaryColor,
                                    style: StrokeStyle(lineWidth: 1, dash: [2.5, 2])
                                )
                        } else if isSelected {
                            barShape
                                .strokeBorder(theme.textPrimary.opacity(0.65), lineWidth: 1)
                        }
                    }
                } else {
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(isSelected ? theme.accent : theme.borderHairline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 2)
                        .opacity(isDimmed ? 0.4 : 1.0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.accessibilitySummary)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var axisLabelsRow: some View {
        GeometryReader { geo in
            let count = max(1, items.count)
            let totalSpacing = barSpacing * CGFloat(max(0, count - 1))
            let columnWidth = max(1, (geo.size.width - totalSpacing) / CGFloat(count))

            ZStack(alignment: .topLeading) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    let isSelected = selectedBarID == item.id
                    let rawCenterX = CGFloat(index) * (columnWidth + barSpacing) + columnWidth / 2
                    let clampedX = min(max(10, rawCenterX), max(10, geo.size.width - 10))

                    if let label = item.axisLabel {
                        Text(label)
                            .font(
                                BLFont.ui(
                                    size: 10,
                                    weight: isSelected ? .semibold : .medium,
                                    tabularNumerals: true
                                )
                            )
                            .foregroundStyle(isSelected ? theme.textPrimary : theme.textTertiary)
                            .fixedSize()
                            .position(x: clampedX, y: 8)
                    } else if isSelected {
                        Circle()
                            .fill(theme.accent)
                            .frame(width: 4, height: 4)
                            .position(x: rawCenterX, y: 8)
                    }
                }
            }
        }
        .frame(height: 16)
        .accessibilityHidden(true)
    }
}

// MARK: - Shared Editorial Subviews & Formatting Helpers

private struct RhythmCardHeader: View {
    let kind: BLEventKind
    let title: String

    var body: some View {
        HStack(spacing: 6) {
            BLEventIcon(kind: kind, size: .sm)
            Text(title)
                .blMicroLabel()
        }
    }
}

private struct RhythmMetricPill: View {
    enum Tone {
        case neutral
        case ok
        case warn
    }

    @Environment(\.blTheme) private var theme

    let text: String
    let tone: Tone

    private var colors: (bg: Color, fg: Color, border: Color) {
        switch tone {
        case .neutral:
            (theme.bgSunken, theme.textSecondary, theme.borderHairline)
        case .ok:
            (theme.ok.tint, theme.ok.ink, .clear)
        case .warn:
            (theme.warn.tint, theme.warn.ink, .clear)
        }
    }

    var body: some View {
        Text(text)
            .font(BLFont.ui(size: 11, weight: .semibold, tabularNumerals: true))
            .foregroundStyle(colors.fg)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: BLRadius.xs, style: .continuous)
                    .fill(colors.bg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: BLRadius.xs, style: .continuous)
                    .strokeBorder(colors.border, lineWidth: BLSpacing.borderWidth)
            )
    }
}

private struct RhythmDetailMetricRow: View {
    @Environment(\.blTheme) private var theme

    let label: String
    let value: String
    let detail: String?
    var valueColor: Color? = nil
    var showTopDivider: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showTopDivider {
                Rectangle()
                    .fill(theme.borderHairline)
                    .frame(height: BLSpacing.borderWidth)
            }

            HStack(alignment: .firstTextBaseline, spacing: BLSpacing.space2) {
                Text(label)
                    .blTextRole(.caption)
                    .foregroundStyle(theme.textSecondary)

                Spacer(minLength: BLSpacing.space2)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(value)
                        .font(BLFont.ui(size: 14, weight: .semibold, tabularNumerals: true))
                        .foregroundStyle(valueColor ?? theme.textPrimary)
                        .multilineTextAlignment(.trailing)

                    if let detail, !detail.isEmpty {
                        Text(detail)
                            .font(BLFont.ui(size: 12, weight: .regular, tabularNumerals: true))
                            .foregroundStyle(theme.textSecondary)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .padding(.vertical, BLSpacing.space2)
        }
    }
}

private struct RhythmSplitSegment: Identifiable {
    var id: String { label }
    let label: String
    let fraction: Double
    let color: Color
}

private struct RhythmSplitBarView: View {
    @Environment(\.blTheme) private var theme

    let title: String
    let segments: [RhythmSplitSegment]

    var body: some View {
        let rawTotalFraction = segments.reduce(0.0) { partial, segment in
            let safeFraction = segment.fraction.isFinite ? max(0, segment.fraction) : 0
            return partial + safeFraction
        }
        let totalFraction = (rawTotalFraction.isFinite && rawTotalFraction > 0.0001) ? rawTotalFraction : 0.0001

        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(BLFont.ui(size: 11, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            GeometryReader { geo in
                let visible = segments.filter { $0.fraction.isFinite && $0.fraction > 0.001 }
                let width = geo.size.width.isFinite ? max(0, geo.size.width) : 0
                let spacingTotal = CGFloat(max(0, visible.count - 1))
                let usableWidth = max(0, width - spacingTotal)

                HStack(spacing: 1) {
                    ForEach(visible) { segment in
                        let safeFraction = segment.fraction.isFinite ? max(0, segment.fraction) : 0
                        let rawNormalized = safeFraction / totalFraction
                        let normalized = rawNormalized.isFinite ? min(1.0, max(0.0, rawNormalized)) : 0
                        let rawSegmentWidth = usableWidth * CGFloat(normalized)
                        let segmentWidth = rawSegmentWidth.isFinite ? max(2, rawSegmentWidth) : 2
                        Rectangle()
                            .fill(segment.color)
                            .frame(width: segmentWidth)
                    }
                }
                .frame(width: width, height: 6, alignment: .leading)
                .background(theme.bgSunken)
                .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
            }
            .frame(height: 6)
            .accessibilityHidden(true)

            BLFlowLayout(horizontalSpacing: 10, verticalSpacing: 4) {
                ForEach(segments) { segment in
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(segment.color)
                            .frame(width: 8, height: 8)
                        Text(segment.label)
                            .font(BLFont.ui(size: 12, weight: .medium, tabularNumerals: true))
                            .foregroundStyle(theme.textSecondary)
                    }
                }
            }
        }
    }
}

private enum RhythmTrendFormat {
    static func volume(oz: Double, ml: Double, unit: VolumeUnit) -> String {
        switch unit {
        case .oz:
            let rounded = (oz * 10.0).rounded() / 10.0
            return FormattingHelpers.formatAmount(rounded, unit: .oz)
        case .ml:
            return FormattingHelpers.formatAmount(ml.rounded(), unit: .ml)
        }
    }

    static func poopCadence(diaper: RhythmDiaperMetrics) -> String? {
        guard diaper.dirtyCount > 0 else { return nil }
        if diaper.avgDirtyPerDay >= 1.0 {
            return "\(FormattingHelpers.formatNumber(diaper.avgDirtyPerDay, maxFractionDigits: 1)) / day"
        }
        if let daysPerPoop = diaper.avgDaysPerPoop {
            let formatted = FormattingHelpers.formatNumber(daysPerPoop, maxFractionDigits: 1)
            let dayNoun = abs(daysPerPoop - 1.0) < 0.05 ? "day" : "days"
            return "Every \(formatted) \(dayNoun)"
        }
        return "\(FormattingHelpers.formatNumber(diaper.avgDirtyPerDay, maxFractionDigits: 1)) / day"
    }

    static func poopTraits(diaper: RhythmDiaperMetrics) -> String? {
        let parts = [
            diaper.mostCommonPoopConsistency.map(FormattingHelpers.formatPoopConsistency),
            diaper.mostCommonPoopColor.map(FormattingHelpers.formatPoopColor)
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
