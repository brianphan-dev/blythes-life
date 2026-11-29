import BlythesLifeShared
import Foundation

// MARK: - Period Selection

public enum RhythmPeriod: String, CaseIterable, Sendable, Hashable, Identifiable {
    case week
    case month
    case year

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .year: "Year"
        }
    }

    public var comparisonLabel: String {
        switch self {
        case .week: "vs prior wk"
        case .month: "vs prior mo"
        case .year: "vs prior yr"
        }
    }
}

// MARK: - Trend Bucket

public struct RhythmTrendBucket: Identifiable, Sendable, Equatable {
    public var id: String
    public var label: String
    public var axisLabel: String?
    public var detailTitle: String
    public var startDate: Date
    public var loggedDayCount: Int
    public var isIncompleteToday: Bool

    public var totalSleepMinutes: Double
    public var napSleepMinutes: Double
    public var nightSleepMinutes: Double
    public var bottleOz: Double
    public var bottleMl: Double
    public var breastMilkBottleOz: Double
    public var breastMilkBottleMl: Double
    public var formulaBottleOz: Double
    public var formulaBottleMl: Double
    public var nursingMinutes: Double
    public var pumpedOz: Double
    public var pumpedMl: Double
    public var wetDiapers: Double
    public var dirtyDiapers: Double
    public var meals: Double

    public init(
        id: String,
        label: String,
        axisLabel: String?,
        detailTitle: String,
        startDate: Date,
        loggedDayCount: Int,
        isIncompleteToday: Bool,
        totalSleepMinutes: Double = 0,
        napSleepMinutes: Double = 0,
        nightSleepMinutes: Double = 0,
        bottleOz: Double = 0,
        bottleMl: Double = 0,
        breastMilkBottleOz: Double = 0,
        breastMilkBottleMl: Double = 0,
        formulaBottleOz: Double = 0,
        formulaBottleMl: Double = 0,
        nursingMinutes: Double = 0,
        pumpedOz: Double = 0,
        pumpedMl: Double = 0,
        wetDiapers: Double = 0,
        dirtyDiapers: Double = 0,
        meals: Double = 0
    ) {
        self.id = id
        self.label = label
        self.axisLabel = axisLabel
        self.detailTitle = detailTitle
        self.startDate = startDate
        self.loggedDayCount = loggedDayCount
        self.isIncompleteToday = isIncompleteToday
        self.totalSleepMinutes = totalSleepMinutes
        self.napSleepMinutes = napSleepMinutes
        self.nightSleepMinutes = nightSleepMinutes
        self.bottleOz = bottleOz
        self.bottleMl = bottleMl
        self.breastMilkBottleOz = breastMilkBottleOz
        self.breastMilkBottleMl = breastMilkBottleMl
        self.formulaBottleOz = formulaBottleOz
        self.formulaBottleMl = formulaBottleMl
        self.nursingMinutes = nursingMinutes
        self.pumpedOz = pumpedOz
        self.pumpedMl = pumpedMl
        self.wetDiapers = wetDiapers
        self.dirtyDiapers = dirtyDiapers
        self.meals = meals
    }
}

// MARK: - Domain Metrics

public struct RhythmSleepMetrics: Sendable, Equatable {
    public var avgTotalMinutesPerDay: Double
    public var avgDayMinutesPerDay: Double
    public var avgNightMinutesPerDay: Double
    public var avgNapsPerDay: Double
    public var avgNapLengthMinutes: Double?
    public var avgLongestNightStretchMinutes: Double?
    public var bestNightStretchMinutes: Double?
    public var avgNightWakingsPerNight: Double?
    public var trackedNightsCount: Int
    public var typicalBedtimeMinutes: Int?
    public var typicalWakeUpMinutes: Int?
    public var avgWakeWindowMinutes: Double?
    public var deltaTotalMinutesPerDay: Double?
    public var deltaNightMinutesPerDay: Double?
    public var deltaLongestStretchMinutes: Double?

    public init(
        avgTotalMinutesPerDay: Double = 0,
        avgDayMinutesPerDay: Double = 0,
        avgNightMinutesPerDay: Double = 0,
        avgNapsPerDay: Double = 0,
        avgNapLengthMinutes: Double? = nil,
        avgLongestNightStretchMinutes: Double? = nil,
        bestNightStretchMinutes: Double? = nil,
        avgNightWakingsPerNight: Double? = nil,
        trackedNightsCount: Int = 0,
        typicalBedtimeMinutes: Int? = nil,
        typicalWakeUpMinutes: Int? = nil,
        avgWakeWindowMinutes: Double? = nil,
        deltaTotalMinutesPerDay: Double? = nil,
        deltaNightMinutesPerDay: Double? = nil,
        deltaLongestStretchMinutes: Double? = nil
    ) {
        self.avgTotalMinutesPerDay = avgTotalMinutesPerDay
        self.avgDayMinutesPerDay = avgDayMinutesPerDay
        self.avgNightMinutesPerDay = avgNightMinutesPerDay
        self.avgNapsPerDay = avgNapsPerDay
        self.avgNapLengthMinutes = avgNapLengthMinutes
        self.avgLongestNightStretchMinutes = avgLongestNightStretchMinutes
        self.bestNightStretchMinutes = bestNightStretchMinutes
        self.avgNightWakingsPerNight = avgNightWakingsPerNight
        self.trackedNightsCount = trackedNightsCount
        self.typicalBedtimeMinutes = typicalBedtimeMinutes
        self.typicalWakeUpMinutes = typicalWakeUpMinutes
        self.avgWakeWindowMinutes = avgWakeWindowMinutes
        self.deltaTotalMinutesPerDay = deltaTotalMinutesPerDay
        self.deltaNightMinutesPerDay = deltaNightMinutesPerDay
        self.deltaLongestStretchMinutes = deltaLongestStretchMinutes
    }
}

public struct RhythmFeedingMetrics: Sendable, Equatable {
    public var avgBottleOzPerDay: Double
    public var avgBottleMlPerDay: Double
    public var avgBottlesPerDay: Double
    public var avgBottleSizeOz: Double?
    public var avgBottleSizeMl: Double?
    public var bottleCount: Int
    public var avgBreastMilkBottleOzPerDay: Double
    public var avgBreastMilkBottleMlPerDay: Double
    public var breastMilkSharePercent: Double?
    public var formulaSharePercent: Double?
    public var mixedSharePercent: Double?
    public var avgNursingMinutesPerDay: Double
    public var avgNursingSessionsPerDay: Double
    public var avgNursingSessionMinutes: Double?
    public var nursingCount: Int
    public var nursingLeftSharePercent: Double?
    public var nursingRightSharePercent: Double?
    public var avgTotalFeedsPerDay: Double
    public var avgDaytimeFeedGapMinutes: Double?
    public var avgMealsPerDay: Double
    public var mealCount: Int
    public var distinctFoodCount: Int
    public var topFoods: [String]
    public var reactionNotesCount: Int
    public var deltaBottleOzPerDay: Double?
    public var deltaBottleMlPerDay: Double?
    public var deltaNursingMinutesPerDay: Double?
    public var deltaMealsPerDay: Double?

    public init(
        avgBottleOzPerDay: Double = 0,
        avgBottleMlPerDay: Double = 0,
        avgBottlesPerDay: Double = 0,
        avgBottleSizeOz: Double? = nil,
        avgBottleSizeMl: Double? = nil,
        bottleCount: Int = 0,
        avgBreastMilkBottleOzPerDay: Double = 0,
        avgBreastMilkBottleMlPerDay: Double = 0,
        breastMilkSharePercent: Double? = nil,
        formulaSharePercent: Double? = nil,
        mixedSharePercent: Double? = nil,
        avgNursingMinutesPerDay: Double = 0,
        avgNursingSessionsPerDay: Double = 0,
        avgNursingSessionMinutes: Double? = nil,
        nursingCount: Int = 0,
        nursingLeftSharePercent: Double? = nil,
        nursingRightSharePercent: Double? = nil,
        avgTotalFeedsPerDay: Double = 0,
        avgDaytimeFeedGapMinutes: Double? = nil,
        avgMealsPerDay: Double = 0,
        mealCount: Int = 0,
        distinctFoodCount: Int = 0,
        topFoods: [String] = [],
        reactionNotesCount: Int = 0,
        deltaBottleOzPerDay: Double? = nil,
        deltaBottleMlPerDay: Double? = nil,
        deltaNursingMinutesPerDay: Double? = nil,
        deltaMealsPerDay: Double? = nil
    ) {
        self.avgBottleOzPerDay = avgBottleOzPerDay
        self.avgBottleMlPerDay = avgBottleMlPerDay
        self.avgBottlesPerDay = avgBottlesPerDay
        self.avgBottleSizeOz = avgBottleSizeOz
        self.avgBottleSizeMl = avgBottleSizeMl
        self.bottleCount = bottleCount
        self.avgBreastMilkBottleOzPerDay = avgBreastMilkBottleOzPerDay
        self.avgBreastMilkBottleMlPerDay = avgBreastMilkBottleMlPerDay
        self.breastMilkSharePercent = breastMilkSharePercent
        self.formulaSharePercent = formulaSharePercent
        self.mixedSharePercent = mixedSharePercent
        self.avgNursingMinutesPerDay = avgNursingMinutesPerDay
        self.avgNursingSessionsPerDay = avgNursingSessionsPerDay
        self.avgNursingSessionMinutes = avgNursingSessionMinutes
        self.nursingCount = nursingCount
        self.nursingLeftSharePercent = nursingLeftSharePercent
        self.nursingRightSharePercent = nursingRightSharePercent
        self.avgTotalFeedsPerDay = avgTotalFeedsPerDay
        self.avgDaytimeFeedGapMinutes = avgDaytimeFeedGapMinutes
        self.avgMealsPerDay = avgMealsPerDay
        self.mealCount = mealCount
        self.distinctFoodCount = distinctFoodCount
        self.topFoods = topFoods
        self.reactionNotesCount = reactionNotesCount
        self.deltaBottleOzPerDay = deltaBottleOzPerDay
        self.deltaBottleMlPerDay = deltaBottleMlPerDay
        self.deltaNursingMinutesPerDay = deltaNursingMinutesPerDay
        self.deltaMealsPerDay = deltaMealsPerDay
    }
}

public struct RhythmPumpTimeOfDayBucket: Identifiable, Sendable, Equatable {
    public enum Slot: String, CaseIterable, Sendable, Hashable {
        case early
        case morning
        case afternoon
        case evening

        public var label: String {
            switch self {
            case .early: "Early"
            case .morning: "Morning"
            case .afternoon: "Afternoon"
            case .evening: "Evening"
            }
        }

        public var shortRange: String {
            switch self {
            case .early: "12a–6a"
            case .morning: "6a–12p"
            case .afternoon: "12p–6p"
            case .evening: "6p–12a"
            }
        }
    }

    public var id: String
    public var slot: Slot
    public var label: String
    public var shortRange: String
    public var sessionCount: Int
    public var avgOz: Double
    public var avgMl: Double

    public init(
        id: String? = nil,
        slot: Slot,
        label: String? = nil,
        shortRange: String? = nil,
        sessionCount: Int = 0,
        avgOz: Double = 0,
        avgMl: Double = 0
    ) {
        self.id = id ?? slot.rawValue
        self.slot = slot
        self.label = label ?? slot.label
        self.shortRange = shortRange ?? slot.shortRange
        self.sessionCount = sessionCount
        self.avgOz = avgOz
        self.avgMl = avgMl
    }
}

public struct RhythmPumpingMetrics: Sendable, Equatable {
    public var sessionCount: Int
    public var totalOz: Double
    public var totalMl: Double
    public var avgOzPerDay: Double
    public var avgMlPerDay: Double
    public var avgSessionsPerDay: Double
    public var avgPerSessionOz: Double?
    public var avgPerSessionMl: Double?
    public var avgDurationMinutes: Double?
    public var netBreastMilkBalanceOzPerDay: Double?
    public var netBreastMilkBalanceMlPerDay: Double?
    public var leftYieldSharePercent: Double?
    public var rightYieldSharePercent: Double?
    public var timeOfDayBuckets: [RhythmPumpTimeOfDayBucket]
    public var deltaOzPerDay: Double?
    public var deltaMlPerDay: Double?

    public init(
        sessionCount: Int = 0,
        totalOz: Double = 0,
        totalMl: Double = 0,
        avgOzPerDay: Double = 0,
        avgMlPerDay: Double = 0,
        avgSessionsPerDay: Double = 0,
        avgPerSessionOz: Double? = nil,
        avgPerSessionMl: Double? = nil,
        avgDurationMinutes: Double? = nil,
        netBreastMilkBalanceOzPerDay: Double? = nil,
        netBreastMilkBalanceMlPerDay: Double? = nil,
        leftYieldSharePercent: Double? = nil,
        rightYieldSharePercent: Double? = nil,
        timeOfDayBuckets: [RhythmPumpTimeOfDayBucket] = RhythmPumpTimeOfDayBucket.Slot.allCases.map {
            RhythmPumpTimeOfDayBucket(slot: $0)
        },
        deltaOzPerDay: Double? = nil,
        deltaMlPerDay: Double? = nil
    ) {
        self.sessionCount = sessionCount
        self.totalOz = totalOz
        self.totalMl = totalMl
        self.avgOzPerDay = avgOzPerDay
        self.avgMlPerDay = avgMlPerDay
        self.avgSessionsPerDay = avgSessionsPerDay
        self.avgPerSessionOz = avgPerSessionOz
        self.avgPerSessionMl = avgPerSessionMl
        self.avgDurationMinutes = avgDurationMinutes
        self.netBreastMilkBalanceOzPerDay = netBreastMilkBalanceOzPerDay
        self.netBreastMilkBalanceMlPerDay = netBreastMilkBalanceMlPerDay
        self.leftYieldSharePercent = leftYieldSharePercent
        self.rightYieldSharePercent = rightYieldSharePercent
        self.timeOfDayBuckets = timeOfDayBuckets
        self.deltaOzPerDay = deltaOzPerDay
        self.deltaMlPerDay = deltaMlPerDay
    }
}

public struct RhythmDiaperMetrics: Sendable, Equatable {
    public var totalCount: Int
    public var wetCount: Int
    public var dirtyCount: Int
    public var bothCount: Int
    public var rashCount: Int
    public var avgTotalPerDay: Double
    public var avgWetPerDay: Double
    public var avgDirtyPerDay: Double
    public var avgDaysPerPoop: Double?
    public var mostCommonPoopConsistency: PoopConsistency?
    public var mostCommonPoopColor: PoopColor?
    public var deltaWetPerDay: Double?
    public var deltaDirtyPerDay: Double?

    public init(
        totalCount: Int = 0,
        wetCount: Int = 0,
        dirtyCount: Int = 0,
        bothCount: Int = 0,
        rashCount: Int = 0,
        avgTotalPerDay: Double = 0,
        avgWetPerDay: Double = 0,
        avgDirtyPerDay: Double = 0,
        avgDaysPerPoop: Double? = nil,
        mostCommonPoopConsistency: PoopConsistency? = nil,
        mostCommonPoopColor: PoopColor? = nil,
        deltaWetPerDay: Double? = nil,
        deltaDirtyPerDay: Double? = nil
    ) {
        self.totalCount = totalCount
        self.wetCount = wetCount
        self.dirtyCount = dirtyCount
        self.bothCount = bothCount
        self.rashCount = rashCount
        self.avgTotalPerDay = avgTotalPerDay
        self.avgWetPerDay = avgWetPerDay
        self.avgDirtyPerDay = avgDirtyPerDay
        self.avgDaysPerPoop = avgDaysPerPoop
        self.mostCommonPoopConsistency = mostCommonPoopConsistency
        self.mostCommonPoopColor = mostCommonPoopColor
        self.deltaWetPerDay = deltaWetPerDay
        self.deltaDirtyPerDay = deltaDirtyPerDay
    }
}

public struct RhythmMedicationSummary: Identifiable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var daysLogged: Int
    public var totalDoses: Int

    public init(id: String, name: String, daysLogged: Int, totalDoses: Int) {
        self.id = id
        self.name = name
        self.daysLogged = daysLogged
        self.totalDoses = totalDoses
    }
}

public struct RhythmHealthMetrics: Sendable, Equatable {
    public var vitaminDDaysLogged: Int
    public var vitaminDAdherencePercent: Double
    public var totalMedicineCount: Int
    public var otherMedications: [RhythmMedicationSummary]
    public var bathCount: Int
    public var avgBathsPerWeek: Double

    public init(
        vitaminDDaysLogged: Int = 0,
        vitaminDAdherencePercent: Double = 0,
        totalMedicineCount: Int = 0,
        otherMedications: [RhythmMedicationSummary] = [],
        bathCount: Int = 0,
        avgBathsPerWeek: Double = 0
    ) {
        self.vitaminDDaysLogged = vitaminDDaysLogged
        self.vitaminDAdherencePercent = vitaminDAdherencePercent
        self.totalMedicineCount = totalMedicineCount
        self.otherMedications = otherMedications
        self.bathCount = bathCount
        self.avgBathsPerWeek = avgBathsPerWeek
    }
}

// MARK: - Period Summary

public struct RhythmPeriodSummary: Sendable, Equatable {
    public var period: RhythmPeriod
    public var rangeTitle: String
    public var periodStart: Date
    public var periodEndExclusive: Date
    public var totalCalendarDays: Int
    public var loggedDayCount: Int
    public var excludedIncompleteToday: Bool
    public var isTodayOnly: Bool
    public var hasPreviousPeriodData: Bool
    public var sleep: RhythmSleepMetrics
    public var feeding: RhythmFeedingMetrics
    public var pumping: RhythmPumpingMetrics
    public var diaper: RhythmDiaperMetrics
    public var health: RhythmHealthMetrics
    public var trendBuckets: [RhythmTrendBucket]

    public init(
        period: RhythmPeriod,
        rangeTitle: String,
        periodStart: Date,
        periodEndExclusive: Date,
        totalCalendarDays: Int,
        loggedDayCount: Int,
        excludedIncompleteToday: Bool,
        isTodayOnly: Bool,
        hasPreviousPeriodData: Bool,
        sleep: RhythmSleepMetrics,
        feeding: RhythmFeedingMetrics,
        pumping: RhythmPumpingMetrics,
        diaper: RhythmDiaperMetrics,
        health: RhythmHealthMetrics,
        trendBuckets: [RhythmTrendBucket]
    ) {
        self.period = period
        self.rangeTitle = rangeTitle
        self.periodStart = periodStart
        self.periodEndExclusive = periodEndExclusive
        self.totalCalendarDays = totalCalendarDays
        self.loggedDayCount = loggedDayCount
        self.excludedIncompleteToday = excludedIncompleteToday
        self.isTodayOnly = isTodayOnly
        self.hasPreviousPeriodData = hasPreviousPeriodData
        self.sleep = sleep
        self.feeding = feeding
        self.pumping = pumping
        self.diaper = diaper
        self.health = health
        self.trendBuckets = trendBuckets
    }

    public var coverageCaption: String {
        if loggedDayCount == 0 {
            return "No entries logged in this period"
        }
        if isTodayOnly {
            return "Today so far"
        }
        let dayNoun = loggedDayCount == 1 ? "day" : "days"
        if excludedIncompleteToday {
            return "Avg / day · \(loggedDayCount) completed \(dayNoun) (excl. today)"
        }
        return "Avg / day · \(loggedDayCount) logged \(dayNoun)"
    }

    /// Produces a calm, clinical plain-text summary suitable for a pediatrician visit or handoff.
    /// Uses middle dots (`·`), en dashes (`–`), zero emoji, and zero exclamation marks.
    public func pediatricianSnapshotText(
        babyName: String,
        ageLabel: String,
        unit: VolumeUnit
    ) -> String {
        let trimmedName = babyName.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = trimmedName.isEmpty ? "Baby" : trimmedName
        let trimmedAge = ageLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        let agePart = trimmedAge.isEmpty ? "" : " (\(trimmedAge))"

        let coveragePart: String = {
            if loggedDayCount == 0 {
                return "no logged days"
            }
            if isTodayOnly {
                return "today so far"
            }
            let dayNoun = loggedDayCount == 1 ? "day" : "days"
            if excludedIncompleteToday {
                return "\(loggedDayCount) completed \(dayNoun), excl. today"
            }
            return "\(loggedDayCount) logged \(dayNoun)"
        }()

        let header = "\(displayName)\(agePart) · \(rangeTitle) (\(coveragePart))"
        guard loggedDayCount > 0 else {
            return "\(header)\nNo entries logged in this period."
        }

        func formatDailyVolume(_ oz: Double, _ ml: Double) -> String {
            switch unit {
            case .oz:
                let rounded = (oz * 10.0).rounded() / 10.0
                return FormattingHelpers.formatAmount(rounded, unit: .oz)
            case .ml:
                return FormattingHelpers.formatAmount(ml.rounded(), unit: .ml)
            }
        }

        var lines: [String] = [header]

        // 1. Sleep
        var sleepParts: [String] = [
            "\(FormattingHelpers.formatDuration(minutes: sleep.avgTotalMinutesPerDay))/day (\(FormattingHelpers.formatDuration(minutes: sleep.avgDayMinutesPerDay)) day · \(FormattingHelpers.formatDuration(minutes: sleep.avgNightMinutesPerDay)) night)"
        ]
        if let avgLongest = sleep.avgLongestNightStretchMinutes {
            var stretchText = "Longest stretch \(FormattingHelpers.formatDuration(minutes: avgLongest))"
            if let best = sleep.bestNightStretchMinutes {
                stretchText += " (best \(FormattingHelpers.formatDuration(minutes: best)))"
            }
            sleepParts.append(stretchText)
        }
        if let avgWakings = sleep.avgNightWakingsPerNight {
            let formatted = FormattingHelpers.formatNumber(avgWakings, maxFractionDigits: 1)
            let noun = abs(avgWakings - 1.0) < 0.05 ? "night waking" : "night wakings"
            sleepParts.append("\(formatted) \(noun)/night")
        }
        if let bedtime = sleep.typicalBedtimeMinutes, let wakeUp = sleep.typicalWakeUpMinutes {
            sleepParts.append(
                "Bed \(FormattingHelpers.formatMinutesFromMidnight(bedtime)) – Wake \(FormattingHelpers.formatMinutesFromMidnight(wakeUp))"
            )
        } else if let bedtime = sleep.typicalBedtimeMinutes {
            sleepParts.append("Bedtime ~\(FormattingHelpers.formatMinutesFromMidnight(bedtime))")
        } else if let wakeUp = sleep.typicalWakeUpMinutes {
            sleepParts.append("Wake ~\(FormattingHelpers.formatMinutesFromMidnight(wakeUp))")
        }
        lines.append("Sleep: " + sleepParts.joined(separator: " · "))

        // 2. Milk & Feeding
        var feedingParts: [String] = []
        if feeding.bottleCount > 0 {
            let bottleText = formatDailyVolume(feeding.avgBottleOzPerDay, feeding.avgBottleMlPerDay)
            var shareItems: [String] = []
            if let bm = feeding.breastMilkSharePercent, bm >= 0.5 {
                shareItems.append("\(FormattingHelpers.formatPercent(bm)) breast milk")
            }
            if let formula = feeding.formulaSharePercent, formula >= 0.5 {
                shareItems.append("\(FormattingHelpers.formatPercent(formula)) formula")
            }
            if let mixed = feeding.mixedSharePercent, mixed >= 0.5 {
                shareItems.append("\(FormattingHelpers.formatPercent(mixed)) mixed")
            }
            if shareItems.isEmpty {
                feedingParts.append("\(bottleText)/day bottles")
            } else {
                feedingParts.append("\(bottleText)/day bottles (\(shareItems.joined(separator: ", ")))")
            }
        }
        if feeding.nursingCount > 0 {
            let durationText = FormattingHelpers.formatDuration(minutes: feeding.avgNursingMinutesPerDay)
            let sessionsText = FormattingHelpers.formatNumber(feeding.avgNursingSessionsPerDay, maxFractionDigits: 1)
            let sessionNoun = abs(feeding.avgNursingSessionsPerDay - 1.0) < 0.05 ? "session" : "sessions"
            feedingParts.append("\(durationText)/day nursing (\(sessionsText) \(sessionNoun)/day)")
        }
        if feeding.bottleCount > 0 || feeding.nursingCount > 0 {
            let feedsText = FormattingHelpers.formatNumber(feeding.avgTotalFeedsPerDay, maxFractionDigits: 1)
            feedingParts.append("\(feedsText) feeds/day")
        } else {
            feedingParts.append("None logged")
        }
        lines.append("Milk & Feeding: " + feedingParts.joined(separator: " · "))

        // 3. Pumping (only when sessions exist)
        if pumping.sessionCount > 0 {
            let pumpedText = formatDailyVolume(pumping.avgOzPerDay, pumping.avgMlPerDay)
            let sessionsText = FormattingHelpers.formatNumber(pumping.avgSessionsPerDay, maxFractionDigits: 1)
            let sessionNoun = abs(pumping.avgSessionsPerDay - 1.0) < 0.05 ? "session" : "sessions"
            var pumpParts = [
                "\(pumpedText)/day",
                "\(sessionsText) \(sessionNoun)/day"
            ]
            if let netOz = pumping.netBreastMilkBalanceOzPerDay,
               let netMl = pumping.netBreastMilkBalanceMlPerDay
            {
                let value = unit == .oz ? netOz : netMl
                if let signed = FormattingHelpers.formatSignedAmountDelta(value, unit: unit) {
                    let direction = value > 0 ? "surplus" : "deficit"
                    pumpParts.append("\(signed)/day \(direction) vs breast milk bottles")
                } else {
                    pumpParts.append("Balanced with breast milk bottles")
                }
            }
            lines.append("Pumping: " + pumpParts.joined(separator: " · "))
        }

        // 4. Solids (only when meals exist)
        if feeding.mealCount > 0 {
            let mealsText = FormattingHelpers.formatNumber(feeding.avgMealsPerDay, maxFractionDigits: 1)
            let mealNoun = abs(feeding.avgMealsPerDay - 1.0) < 0.05 ? "meal" : "meals"
            var solidParts = ["\(mealsText) \(mealNoun)/day"]
            if feeding.distinctFoodCount > 0 {
                let foodNoun = feeding.distinctFoodCount == 1 ? "food" : "foods"
                var foodText = "\(feeding.distinctFoodCount) distinct \(foodNoun)"
                if !feeding.topFoods.isEmpty {
                    foodText += " (\(feeding.topFoods.joined(separator: ", ")))"
                }
                solidParts.append(foodText)
            }
            if feeding.reactionNotesCount > 0 {
                let noteNoun = feeding.reactionNotesCount == 1 ? "note" : "notes"
                solidParts.append("\(feeding.reactionNotesCount) reaction \(noteNoun)")
            }
            lines.append("Solids: " + solidParts.joined(separator: " · "))
        }

        // 5. Diapers
        let wetText = FormattingHelpers.formatNumber(diaper.avgWetPerDay, maxFractionDigits: 1)
        let dirtyText = FormattingHelpers.formatNumber(diaper.avgDirtyPerDay, maxFractionDigits: 1)
        var diaperParts = [
            "\(wetText) wet/day",
            "\(dirtyText) dirty/day"
        ]
        if let daysPerPoop = diaper.avgDaysPerPoop {
            let cadenceText = FormattingHelpers.formatNumber(daysPerPoop, maxFractionDigits: 1)
            let dayNoun = abs(daysPerPoop - 1.0) < 0.05 ? "day" : "days"
            diaperParts.append("1 poop per \(cadenceText) \(dayNoun)")
        }
        let poopTraits = [
            diaper.mostCommonPoopConsistency.map { FormattingHelpers.formatPoopConsistency($0).lowercased() },
            diaper.mostCommonPoopColor.map { FormattingHelpers.formatPoopColor($0).lowercased() }
        ].compactMap { $0 }
        if !poopTraits.isEmpty {
            diaperParts.append("Typically \(poopTraits.joined(separator: ", "))")
        }
        if diaper.rashCount > 0 {
            let rashNoun = diaper.rashCount == 1 ? "entry" : "entries"
            diaperParts.append("\(diaper.rashCount) rash \(rashNoun)")
        }
        lines.append("Diapers: " + diaperParts.joined(separator: " · "))

        // 6. Supplements & Meds (only when Vitamin D or meds exist)
        if health.vitaminDDaysLogged > 0 || health.totalMedicineCount > 0 {
            var medParts: [String] = []
            if health.vitaminDDaysLogged > 0 {
                let dayNoun = loggedDayCount == 1 ? "day" : "days"
                medParts.append(
                    "Vitamin D \(health.vitaminDDaysLogged) of \(loggedDayCount) \(dayNoun) (\(FormattingHelpers.formatPercent(health.vitaminDAdherencePercent)))"
                )
            }
            for med in health.otherMedications {
                let doseNoun = med.totalDoses == 1 ? "dose" : "doses"
                medParts.append("\(med.name) (\(med.totalDoses) \(doseNoun))")
            }
            if !medParts.isEmpty {
                lines.append("Supplements & Meds: " + medParts.joined(separator: " · "))
            }
        }

        return lines.joined(separator: "\n")
    }
}

// MARK: - Analytics Engine

public enum RhythmPeriodAnalytics: Sendable {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")
    private static let reactionKeywords = ["reaction", "rash", "hives", "allergy"]
    private static let monthShortNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    private static let monthInitials = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]
    private static let monthFullNames = [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    public static func summarize(
        events: [EventDTO],
        period: RhythmPeriod,
        anchorDate: Date,
        now: Date,
        timeZone: TimeZone = .current
    ) -> RhythmPeriodSummary {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let bounds = computePeriodBounds(
            period: period,
            anchorDate: anchorDate,
            now: now,
            calendar: calendar,
            timeZone: timeZone
        )

        // Single O(N) pre-filter across [prevStart - 36h, periodEndExclusive + 36h].
        let globalFloor = bounds.previousStart.addingTimeInterval(-36 * 3600)
        let globalCeiling = bounds.periodEndExclusive.addingTimeInterval(36 * 3600)

        var windowEvents: [EventDTO] = []
        windowEvents.reserveCapacity(min(events.count, 512))
        for event in events {
            guard event.deletedAt == nil, !event.isOpenLiveTimer else { continue }
            if case .sleep = event.metadata {
                guard let endedAt = event.endedAt, endedAt > event.startedAt else { continue }
                if event.startedAt < globalCeiling && endedAt >= globalFloor {
                    windowEvents.append(event)
                }
            } else {
                let effectiveEnd = event.endedAt ?? event.startedAt
                if event.startedAt < globalCeiling && effectiveEnd >= globalFloor {
                    windowEvents.append(event)
                }
            }
        }

        let current = aggregateWindow(
            events: windowEvents,
            period: period,
            start: bounds.periodStart,
            endExclusive: bounds.periodEndExclusive,
            todayStart: bounds.todayStart,
            nextDayAfterTodayStart: bounds.nextDayAfterTodayStart,
            calendar: calendar,
            timeZone: timeZone,
            buildTrendBuckets: true
        )

        let previous = aggregateWindow(
            events: windowEvents,
            period: period,
            start: bounds.previousStart,
            endExclusive: bounds.previousEndExclusive,
            todayStart: bounds.todayStart,
            nextDayAfterTodayStart: bounds.nextDayAfterTodayStart,
            calendar: calendar,
            timeZone: timeZone,
            buildTrendBuckets: false
        )

        let hasPreviousPeriodData = previous.loggedDayCount > 0
        var sleep = current.sleep
        var feeding = current.feeding
        var pumping = current.pumping
        var diaper = current.diaper

        if current.loggedDayCount > 0 && hasPreviousPeriodData {
            sleep.deltaTotalMinutesPerDay = sleep.avgTotalMinutesPerDay - previous.sleep.avgTotalMinutesPerDay
            sleep.deltaNightMinutesPerDay = sleep.avgNightMinutesPerDay - previous.sleep.avgNightMinutesPerDay
            if let curStretch = sleep.avgLongestNightStretchMinutes,
               let prevStretch = previous.sleep.avgLongestNightStretchMinutes
            {
                sleep.deltaLongestStretchMinutes = curStretch - prevStretch
            }

            feeding.deltaBottleOzPerDay = feeding.avgBottleOzPerDay - previous.feeding.avgBottleOzPerDay
            feeding.deltaBottleMlPerDay = feeding.avgBottleMlPerDay - previous.feeding.avgBottleMlPerDay
            feeding.deltaNursingMinutesPerDay = feeding.avgNursingMinutesPerDay - previous.feeding.avgNursingMinutesPerDay
            feeding.deltaMealsPerDay = feeding.avgMealsPerDay - previous.feeding.avgMealsPerDay

            pumping.deltaOzPerDay = pumping.avgOzPerDay - previous.pumping.avgOzPerDay
            pumping.deltaMlPerDay = pumping.avgMlPerDay - previous.pumping.avgMlPerDay

            diaper.deltaWetPerDay = diaper.avgWetPerDay - previous.diaper.avgWetPerDay
            diaper.deltaDirtyPerDay = diaper.avgDirtyPerDay - previous.diaper.avgDirtyPerDay
        }

        return RhythmPeriodSummary(
            period: period,
            rangeTitle: bounds.rangeTitle,
            periodStart: bounds.periodStart,
            periodEndExclusive: bounds.periodEndExclusive,
            totalCalendarDays: current.totalCalendarDays,
            loggedDayCount: current.loggedDayCount,
            excludedIncompleteToday: current.excludedIncompleteToday,
            isTodayOnly: current.isTodayOnly,
            hasPreviousPeriodData: hasPreviousPeriodData,
            sleep: sleep,
            feeding: feeding,
            pumping: pumping,
            diaper: diaper,
            health: current.health,
            trendBuckets: current.trendBuckets
        )
    }

    // MARK: - Period Bounds

    struct PeriodBounds {
        let periodStart: Date
        let periodEndExclusive: Date
        let previousStart: Date
        let previousEndExclusive: Date
        let todayStart: Date
        let nextDayAfterTodayStart: Date
        let rangeTitle: String
        let clampedAnchorDay: Date
    }

    static func computePeriodBounds(
        period: RhythmPeriod,
        anchorDate: Date,
        now: Date,
        calendar: Calendar,
        timeZone: TimeZone
    ) -> PeriodBounds {
        let todayStart = calendar.startOfDay(for: now)
        let nextDayAfterTodayStart = calendar.date(byAdding: .day, value: 1, to: todayStart)
            ?? todayStart.addingTimeInterval(24 * 3600)
        let clampedAnchorDay = min(calendar.startOfDay(for: anchorDate), todayStart)

        switch period {
        case .week:
            let start = calendar.date(byAdding: .day, value: -6, to: clampedAnchorDay) ?? clampedAnchorDay
            let endExclusive = calendar.date(byAdding: .day, value: 1, to: clampedAnchorDay)
                ?? clampedAnchorDay.addingTimeInterval(24 * 3600)
            let prevStart = calendar.date(byAdding: .day, value: -7, to: start) ?? start
            let title = FormattingHelpers.formatWeekRange(
                start: start,
                end: clampedAnchorDay,
                timeZone: timeZone,
                referenceDate: now
            )
            return PeriodBounds(
                periodStart: start,
                periodEndExclusive: endExclusive,
                previousStart: prevStart,
                previousEndExclusive: start,
                todayStart: todayStart,
                nextDayAfterTodayStart: nextDayAfterTodayStart,
                rangeTitle: title,
                clampedAnchorDay: clampedAnchorDay
            )

        case .month:
            let currentMonthStart = startOfMonth(for: todayStart, calendar: calendar)
            let start = min(startOfMonth(for: clampedAnchorDay, calendar: calendar), currentMonthStart)
            let endExclusive = calendar.date(byAdding: .month, value: 1, to: start) ?? start
            let prevStart = calendar.date(byAdding: .month, value: -1, to: start) ?? start
            let title = FormattingHelpers.formatMonthYear(start, timeZone: timeZone)
            return PeriodBounds(
                periodStart: start,
                periodEndExclusive: endExclusive,
                previousStart: prevStart,
                previousEndExclusive: start,
                todayStart: todayStart,
                nextDayAfterTodayStart: nextDayAfterTodayStart,
                rangeTitle: title,
                clampedAnchorDay: clampedAnchorDay
            )

        case .year:
            let currentYearStart = startOfYear(for: todayStart, calendar: calendar)
            let start = min(startOfYear(for: clampedAnchorDay, calendar: calendar), currentYearStart)
            let endExclusive = calendar.date(byAdding: .year, value: 1, to: start) ?? start
            let prevStart = calendar.date(byAdding: .year, value: -1, to: start) ?? start
            let title = FormattingHelpers.formatYear(start, timeZone: timeZone)
            return PeriodBounds(
                periodStart: start,
                periodEndExclusive: endExclusive,
                previousStart: prevStart,
                previousEndExclusive: start,
                todayStart: todayStart,
                nextDayAfterTodayStart: nextDayAfterTodayStart,
                rangeTitle: title,
                clampedAnchorDay: clampedAnchorDay
            )
        }
    }

    static func startOfMonth(for date: Date, calendar: Calendar) -> Date {
        let comps = calendar.dateComponents([.year, .month], from: date)
        let first = calendar.date(from: DateComponents(year: comps.year, month: comps.month, day: 1)) ?? date
        return calendar.startOfDay(for: first)
    }

    static func startOfYear(for date: Date, calendar: Calendar) -> Date {
        let year = calendar.component(.year, from: date)
        let jan1 = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? date
        return calendar.startOfDay(for: jan1)
    }

    // MARK: - Window Aggregation

    private struct DayAccumulator {
        var hasActivity = false
        var napSleepMinutes: Double = 0
        var nightSleepMinutes: Double = 0
        var bottleOz: Double = 0
        var bottleMl: Double = 0
        var breastMilkBottleOz: Double = 0
        var breastMilkBottleMl: Double = 0
        var formulaBottleOz: Double = 0
        var formulaBottleMl: Double = 0
        var nursingMinutes: Double = 0
        var pumpedOz: Double = 0
        var pumpedMl: Double = 0
        var wetDiapers: Int = 0
        var dirtyDiapers: Int = 0
        var meals: Int = 0
    }

    private struct SleepSegment {
        let startedAt: Date
        let endedAt: Date
        let isNight: Bool
    }

    private struct WindowAggregateResult {
        let totalCalendarDays: Int
        let loggedDayCount: Int
        let excludedIncompleteToday: Bool
        let isTodayOnly: Bool
        let sleep: RhythmSleepMetrics
        let feeding: RhythmFeedingMetrics
        let pumping: RhythmPumpingMetrics
        let diaper: RhythmDiaperMetrics
        let health: RhythmHealthMetrics
        let trendBuckets: [RhythmTrendBucket]
    }

    private static func aggregateWindow(
        events: [EventDTO],
        period: RhythmPeriod,
        start: Date,
        endExclusive: Date,
        todayStart: Date,
        nextDayAfterTodayStart: Date,
        calendar: Calendar,
        timeZone: TimeZone,
        buildTrendBuckets: Bool
    ) -> WindowAggregateResult {
        // Precompute exact DST-aware day boundaries [dayStarts[0] ... dayStarts[dayCount]].
        let estimatedDays = max(1, calendar.dateComponents([.day], from: start, to: endExclusive).day ?? 1)
        var dayDates: [Date] = []
        dayDates.reserveCapacity(estimatedDays + 1)
        var dayTimestamps: [TimeInterval] = []
        dayTimestamps.reserveCapacity(estimatedDays + 1)

        var cursor = start
        var safety = 0
        while cursor < endExclusive && safety < 400 {
            dayDates.append(cursor)
            dayTimestamps.append(cursor.timeIntervalSinceReferenceDate)
            let nextRaw = calendar.date(byAdding: .day, value: 1, to: cursor)
                ?? cursor.addingTimeInterval(24 * 3600)
            let nextDay = calendar.startOfDay(for: nextRaw)
            if nextDay <= cursor {
                break
            }
            cursor = nextDay
            safety += 1
        }
        dayDates.append(endExclusive)
        dayTimestamps.append(endExclusive.timeIntervalSinceReferenceDate)

        let dayCount = max(0, dayDates.count - 1)
        guard dayCount > 0 else {
            return WindowAggregateResult(
                totalCalendarDays: 0,
                loggedDayCount: 0,
                excludedIncompleteToday: false,
                isTodayOnly: false,
                sleep: RhythmSleepMetrics(),
                feeding: RhythmFeedingMetrics(),
                pumping: RhythmPumpingMetrics(),
                diaper: RhythmDiaperMetrics(),
                health: RhythmHealthMetrics(),
                trendBuckets: []
            )
        }

        let startTs = dayTimestamps[0]
        let endTs = dayTimestamps[dayCount]
        let todayTs = todayStart.timeIntervalSinceReferenceDate
        let upperBoundTs = min(endTs, nextDayAfterTodayStart.timeIntervalSinceReferenceDate)

        func dayIndex(for timestamp: TimeInterval) -> Int? {
            guard timestamp >= startTs && timestamp < endTs else { return nil }
            var low = 0
            var high = dayCount - 1
            while low <= high {
                let mid = (low + high) >> 1
                if timestamp < dayTimestamps[mid] {
                    high = mid - 1
                } else if timestamp >= dayTimestamps[mid + 1] {
                    low = mid + 1
                } else {
                    return mid
                }
            }
            return nil
        }

        func localClockMinutes(for date: Date, dayIdx: Int?) -> Double {
            if let idx = dayIdx,
               dayTimestamps[idx + 1] - dayTimestamps[idx] == 86_400
            {
                let seconds = date.timeIntervalSinceReferenceDate - dayTimestamps[idx]
                return max(0, min(1439.9999, seconds / 60.0))
            }
            let comps = calendar.dateComponents([.hour, .minute, .second], from: date)
            let hour = comps.hour ?? 0
            let minute = comps.minute ?? 0
            let second = comps.second ?? 0
            return Double(hour * 60 + minute) + Double(second) / 60.0
        }

        func localHour(for date: Date, dayIdx: Int) -> Int {
            if dayTimestamps[dayIdx + 1] - dayTimestamps[dayIdx] == 86_400 {
                let seconds = date.timeIntervalSinceReferenceDate - dayTimestamps[dayIdx]
                return max(0, min(23, Int(seconds / 3600.0)))
            }
            return calendar.component(.hour, from: date)
        }

        // Pass 1: Build per-day totals (used for logged-day discovery and trend buckets)
        // and collect sleep segments for overnight/wake-window calculations.
        var days = Array(repeating: DayAccumulator(), count: dayCount)
        var periodEvents: [(event: EventDTO, dayIdx: Int)] = []
        periodEvents.reserveCapacity(min(events.count, 512))
        var sleepSegments: [SleepSegment] = []
        let sleepSearchFloor = startTs - 24 * 3600
        let sleepSearchCeiling = upperBoundTs + 24 * 3600

        for event in events {
            let eventStartTs = event.startedAt.timeIntervalSinceReferenceDate

            switch event.metadata {
            case .sleep(let meta):
                guard let endedAt = event.endedAt, endedAt > event.startedAt else { continue }
                let eventEndTs = endedAt.timeIntervalSinceReferenceDate
                if eventStartTs < sleepSearchCeiling && eventEndTs > sleepSearchFloor {
                    sleepSegments.append(
                        SleepSegment(startedAt: event.startedAt, endedAt: endedAt, isNight: meta.sleepType == .night)
                    )
                }

                // Clip sleep span against [startTs, upperBoundTs)
                if eventEndTs > startTs && eventStartTs < upperBoundTs {
                    let effectiveClipEnd = min(eventEndTs, upperBoundTs)
                    var idx: Int
                    if eventStartTs <= startTs {
                        idx = 0
                    } else if let found = dayIndex(for: eventStartTs) {
                        idx = found
                    } else {
                        idx = dayCount
                    }
                    while idx < dayCount && dayTimestamps[idx] < effectiveClipEnd {
                        let clippedStart = max(eventStartTs, dayTimestamps[idx])
                        let clippedEnd = min(effectiveClipEnd, dayTimestamps[idx + 1])
                        let minutes = (clippedEnd - clippedStart) / 60.0
                        if minutes > 0 {
                            days[idx].hasActivity = true
                            if meta.sleepType == .nap {
                                days[idx].napSleepMinutes += minutes
                            } else {
                                days[idx].nightSleepMinutes += minutes
                            }
                        }
                        idx += 1
                    }
                }

                if eventStartTs < upperBoundTs, let startIdx = dayIndex(for: eventStartTs) {
                    periodEvents.append((event, startIdx))
                }

            case .feeding(let meta):
                guard eventStartTs < upperBoundTs, let idx = dayIndex(for: eventStartTs) else { continue }
                days[idx].hasActivity = true
                if meta.method == .breast {
                    let mins = resolvedNursingDurationMinutes(event: event, meta: meta)
                    days[idx].nursingMinutes += mins
                } else {
                    let ml = max(0, meta.amountMl ?? 0)
                    let oz = UnitConversion.mlToOz(ml)
                    days[idx].bottleMl += ml
                    days[idx].bottleOz += oz
                    switch meta.substance {
                    case .breastMilk:
                        days[idx].breastMilkBottleMl += ml
                        days[idx].breastMilkBottleOz += oz
                    case .formula:
                        days[idx].formulaBottleMl += ml
                        days[idx].formulaBottleOz += oz
                    case .mixed:
                        break
                    }
                }
                periodEvents.append((event, idx))

            case .pump(let meta):
                guard eventStartTs < upperBoundTs, let idx = dayIndex(for: eventStartTs) else { continue }
                days[idx].hasActivity = true
                let ml = resolvedPumpAmountMl(meta: meta)
                let oz = UnitConversion.mlToOz(ml)
                days[idx].pumpedMl += ml
                days[idx].pumpedOz += oz
                periodEvents.append((event, idx))

            case .diaper(let meta):
                guard eventStartTs < upperBoundTs, let idx = dayIndex(for: eventStartTs) else { continue }
                days[idx].hasActivity = true
                if meta.peeSize != nil {
                    days[idx].wetDiapers += 1
                }
                if meta.poopSize != nil {
                    days[idx].dirtyDiapers += 1
                }
                periodEvents.append((event, idx))

            case .meal:
                guard eventStartTs < upperBoundTs, let idx = dayIndex(for: eventStartTs) else { continue }
                days[idx].hasActivity = true
                days[idx].meals += 1
                periodEvents.append((event, idx))

            case .bath, .medicine, .note:
                guard eventStartTs < upperBoundTs, let idx = dayIndex(for: eventStartTs) else { continue }
                days[idx].hasActivity = true
                periodEvents.append((event, idx))
            }
        }

        // Determine Incomplete Today exclusion and included day mask.
        let todayIdx = dayIndex(for: todayTs)
        var earlierLoggedCount = 0
        for idx in 0 ..< dayCount where dayTimestamps[idx] < todayTs && days[idx].hasActivity {
            earlierLoggedCount += 1
        }

        var includedDayMask = Array(repeating: false, count: dayCount)
        let excludedIncompleteToday: Bool
        let isTodayOnly: Bool

        if let tIdx = todayIdx {
            if earlierLoggedCount > 0 {
                excludedIncompleteToday = true
                isTodayOnly = false
                for idx in 0 ..< tIdx where days[idx].hasActivity {
                    includedDayMask[idx] = true
                }
            } else if days[tIdx].hasActivity {
                excludedIncompleteToday = false
                isTodayOnly = true
                includedDayMask[tIdx] = true
            } else {
                excludedIncompleteToday = false
                isTodayOnly = false
            }
        } else {
            excludedIncompleteToday = false
            isTodayOnly = false
            for idx in 0 ..< dayCount where dayTimestamps[idx] < upperBoundTs && days[idx].hasActivity {
                includedDayMask[idx] = true
            }
        }

        var loggedDayCount = 0
        var sumNapSleepMinutes = 0.0
        var sumNightSleepMinutes = 0.0
        for idx in 0 ..< dayCount where includedDayMask[idx] {
            loggedDayCount += 1
            sumNapSleepMinutes += days[idx].napSleepMinutes
            sumNightSleepMinutes += days[idx].nightSleepMinutes
        }

        // Build trend buckets if requested (even when loggedDayCount == 0, the chart axis still renders).
        let trendBuckets: [RhythmTrendBucket] = buildTrendBuckets
            ? makeTrendBuckets(
                period: period,
                dayDates: dayDates,
                dayTimestamps: dayTimestamps,
                days: days,
                todayIdx: todayIdx,
                todayTs: todayTs,
                calendar: calendar,
                timeZone: timeZone
            )
            : []

        guard loggedDayCount > 0 else {
            return WindowAggregateResult(
                totalCalendarDays: dayCount,
                loggedDayCount: 0,
                excludedIncompleteToday: excludedIncompleteToday,
                isTodayOnly: isTodayOnly,
                sleep: RhythmSleepMetrics(),
                feeding: RhythmFeedingMetrics(),
                pumping: RhythmPumpingMetrics(),
                diaper: RhythmDiaperMetrics(),
                health: RhythmHealthMetrics(),
                trendBuckets: trendBuckets
            )
        }

        let loggedDaysDouble = Double(loggedDayCount)

        // Pass 2: Detailed metrics across included days.
        var napCount = 0
        var napDurationSum = 0.0

        var bottleCount = 0
        var totalBottleOz = 0.0
        var totalBottleMl = 0.0
        var bmBottleOz = 0.0
        var bmBottleMl = 0.0
        var formulaBottleMl = 0.0
        var mixedBottleMl = 0.0
        var bmBottleCount = 0
        var formulaBottleCount = 0
        var mixedBottleCount = 0

        var nursingCount = 0
        var totalNursingMinutes = 0.0
        var nursingLeftWeightSec = 0.0
        var nursingRightWeightSec = 0.0

        var daytimeFeedStartsByDay: [Int: [Date]] = [:]

        var mealCount = 0
        var foodCounts: [String: Int] = [:]
        var reactionNotesCount = 0

        var pumpSessionCount = 0
        var totalPumpedOz = 0.0
        var totalPumpedMl = 0.0
        var pumpDurationSum = 0.0
        var pumpDurationCount = 0
        var pumpLeftYieldMl = 0.0
        var pumpRightYieldMl = 0.0
        var pumpSlotCounts = Array(repeating: 0, count: 4)
        var pumpSlotOz = Array(repeating: 0.0, count: 4)
        var pumpSlotMl = Array(repeating: 0.0, count: 4)

        var diaperTotalCount = 0
        var diaperWetCount = 0
        var diaperDirtyCount = 0
        var diaperBothCount = 0
        var diaperRashCount = 0
        var poopConsistencyCounts: [PoopConsistency: Int] = [:]
        var poopColorCounts: [PoopColor: Int] = [:]

        var vitaminDDayIndices: Set<Int> = []
        var totalMedicineCount = 0
        var otherMedStats: [String: (name: String, days: Set<Int>, doses: Int)] = [:]
        var bathCount = 0

        for (event, idx) in periodEvents where includedDayMask[idx] {
            switch event.metadata {
            case .sleep(let meta):
                if meta.sleepType == .nap, let endedAt = event.endedAt, endedAt > event.startedAt {
                    napCount += 1
                    napDurationSum += endedAt.timeIntervalSince(event.startedAt) / 60.0
                }

            case .feeding(let meta):
                let clockMins = localClockMinutes(for: event.startedAt, dayIdx: idx)
                if clockMins >= 360.0 && clockMins <= 1260.0 {
                    daytimeFeedStartsByDay[idx, default: []].append(event.startedAt)
                }

                if meta.method == .breast {
                    nursingCount += 1
                    let mins = resolvedNursingDurationMinutes(event: event, meta: meta)
                    totalNursingMinutes += mins

                    let leftSec = max(0, meta.leftDurationSeconds ?? 0)
                    let rightSec = max(0, meta.rightDurationSeconds ?? 0)
                    if leftSec + rightSec > 0 {
                        nursingLeftWeightSec += Double(leftSec)
                        nursingRightWeightSec += Double(rightSec)
                    } else if let side = meta.side {
                        let weight = max(60.0, mins * 60.0)
                        switch side {
                        case .left:
                            nursingLeftWeightSec += weight
                        case .right:
                            nursingRightWeightSec += weight
                        case .both:
                            nursingLeftWeightSec += weight / 2.0
                            nursingRightWeightSec += weight / 2.0
                        }
                    }
                } else {
                    bottleCount += 1
                    let ml = max(0, meta.amountMl ?? 0)
                    let oz = UnitConversion.mlToOz(ml)
                    totalBottleMl += ml
                    totalBottleOz += oz
                    switch meta.substance {
                    case .breastMilk:
                        bmBottleCount += 1
                        bmBottleMl += ml
                        bmBottleOz += oz
                    case .formula:
                        formulaBottleCount += 1
                        formulaBottleMl += ml
                    case .mixed:
                        mixedBottleCount += 1
                        mixedBottleMl += ml
                    }
                }

            case .pump(let meta):
                pumpSessionCount += 1
                let ml = resolvedPumpAmountMl(meta: meta)
                let oz = UnitConversion.mlToOz(ml)
                totalPumpedMl += ml
                totalPumpedOz += oz

                if let duration = resolvedPumpDurationMinutes(event: event, meta: meta) {
                    pumpDurationSum += duration
                    pumpDurationCount += 1
                }

                let leftMl = max(0, meta.leftAmountMl ?? 0)
                let rightMl = max(0, meta.rightAmountMl ?? 0)
                if leftMl > 0 || rightMl > 0 {
                    pumpLeftYieldMl += leftMl
                    pumpRightYieldMl += rightMl
                }

                let hour = localHour(for: event.startedAt, dayIdx: idx)
                let slotIdx = min(3, max(0, hour / 6))
                pumpSlotCounts[slotIdx] += 1
                pumpSlotOz[slotIdx] += oz
                pumpSlotMl[slotIdx] += ml

            case .diaper(let meta):
                diaperTotalCount += 1
                let isWet = meta.peeSize != nil
                let isDirty = meta.poopSize != nil
                if isWet { diaperWetCount += 1 }
                if isDirty { diaperDirtyCount += 1 }
                if isWet && isDirty { diaperBothCount += 1 }
                if meta.rash { diaperRashCount += 1 }
                if let consistency = meta.poopConsistency {
                    poopConsistencyCounts[consistency, default: 0] += 1
                }
                if let color = meta.poopColor {
                    poopColorCounts[color, default: 0] += 1
                }

            case .meal:
                mealCount += 1
                if let notes = event.notes {
                    let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        let lowered = trimmed.lowercased()
                        if reactionKeywords.contains(where: { lowered.contains($0) }) {
                            reactionNotesCount += 1
                        }
                        for food in parseFoods(from: trimmed) {
                            foodCounts[food, default: 0] += 1
                        }
                    }
                }

            case .medicine(let meta):
                totalMedicineCount += 1
                let trimmedName = meta.name.trimmingCharacters(in: .whitespacesAndNewlines)
                if isVitaminD(name: trimmedName) {
                    vitaminDDayIndices.insert(idx)
                } else {
                    let displayName = trimmedName.isEmpty ? "Medicine" : trimmedName
                    let key = displayName.lowercased()
                    if var existing = otherMedStats[key] {
                        existing.days.insert(idx)
                        existing.doses += 1
                        otherMedStats[key] = existing
                    } else {
                        otherMedStats[key] = (name: displayName, days: [idx], doses: 1)
                    }
                }

            case .bath:
                bathCount += 1

            case .note:
                break
            }
        }

        // Sleep overnight grouping (+8h morning-date key) & wake windows.
        sleepSegments.sort { lhs, rhs in
            if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
            return lhs.endedAt < rhs.endedAt
        }

        var nightSegmentsByDay: [Int: [SleepSegment]] = [:]
        var wakeWindowSum = 0.0
        var wakeWindowCount = 0
        var prevSleepEnd: Date?
        var prevSleepWasNight = false

        for segment in sleepSegments {
            if segment.isNight {
                let nightKeyTs = segment.startedAt.timeIntervalSinceReferenceDate + 8 * 3600
                if let nightDayIdx = dayIndex(for: nightKeyTs), includedDayMask[nightDayIdx] {
                    nightSegmentsByDay[nightDayIdx, default: []].append(segment)
                }
            }

            if let lastEnd = prevSleepEnd {
                if segment.startedAt >= lastEnd {
                    if !(prevSleepWasNight && segment.isNight) {
                        let gapMinutes = segment.startedAt.timeIntervalSince(lastEnd) / 60.0
                        if gapMinutes >= 30.0 && gapMinutes <= 480.0,
                           let wakeDayIdx = dayIndex(for: lastEnd.timeIntervalSinceReferenceDate),
                           includedDayMask[wakeDayIdx]
                        {
                            wakeWindowSum += gapMinutes
                            wakeWindowCount += 1
                        }
                    }
                    prevSleepEnd = segment.endedAt
                    prevSleepWasNight = segment.isNight
                } else if segment.endedAt > lastEnd {
                    prevSleepEnd = segment.endedAt
                    prevSleepWasNight = segment.isNight
                }
            } else {
                prevSleepEnd = segment.endedAt
                prevSleepWasNight = segment.isNight
            }
        }

        var longestStretchSum = 0.0
        var bestNightStretch: Double?
        var totalNightWakings = 0
        var bedtimeMinutes: [Double] = []
        var wakeUpMinutes: [Double] = []

        for (_, segments) in nightSegmentsByDay {
            guard let first = segments.first else { continue }
            var nightLongest = 0.0
            var runningEnd = first.endedAt
            var latestEnd = first.endedAt
            var nightWakings = 0

            for (index, seg) in segments.enumerated() {
                let duration = seg.endedAt.timeIntervalSince(seg.startedAt) / 60.0
                if duration > nightLongest {
                    nightLongest = duration
                }
                if seg.endedAt > latestEnd {
                    latestEnd = seg.endedAt
                }
                if index > 0 {
                    let gapSeconds = seg.startedAt.timeIntervalSince(runningEnd)
                    if gapSeconds >= 5.0 * 60.0 {
                        nightWakings += 1
                    }
                    if seg.endedAt > runningEnd {
                        runningEnd = seg.endedAt
                    }
                }
            }

            longestStretchSum += nightLongest
            bestNightStretch = max(bestNightStretch ?? 0, nightLongest)
            totalNightWakings += nightWakings

            let bedDayIdx = dayIndex(for: first.startedAt.timeIntervalSinceReferenceDate)
            bedtimeMinutes.append(localClockMinutes(for: first.startedAt, dayIdx: bedDayIdx))

            let wakeHour = calendar.component(.hour, from: latestEnd)
            if (4 ..< 12).contains(wakeHour) {
                let wakeDayIdx = dayIndex(for: latestEnd.timeIntervalSinceReferenceDate)
                wakeUpMinutes.append(localClockMinutes(for: latestEnd, dayIdx: wakeDayIdx))
            }
        }

        let trackedNightsCount = nightSegmentsByDay.count
        let sleepMetrics = RhythmSleepMetrics(
            avgTotalMinutesPerDay: (sumNapSleepMinutes + sumNightSleepMinutes) / loggedDaysDouble,
            avgDayMinutesPerDay: sumNapSleepMinutes / loggedDaysDouble,
            avgNightMinutesPerDay: sumNightSleepMinutes / loggedDaysDouble,
            avgNapsPerDay: Double(napCount) / loggedDaysDouble,
            avgNapLengthMinutes: napCount > 0 ? napDurationSum / Double(napCount) : nil,
            avgLongestNightStretchMinutes: trackedNightsCount > 0 ? longestStretchSum / Double(trackedNightsCount) : nil,
            bestNightStretchMinutes: trackedNightsCount > 0 ? bestNightStretch : nil,
            avgNightWakingsPerNight: trackedNightsCount > 0 ? Double(totalNightWakings) / Double(trackedNightsCount) : nil,
            trackedNightsCount: trackedNightsCount,
            typicalBedtimeMinutes: circularMeanMinutes(bedtimeMinutes),
            typicalWakeUpMinutes: circularMeanMinutes(wakeUpMinutes),
            avgWakeWindowMinutes: wakeWindowCount > 0 ? wakeWindowSum / Double(wakeWindowCount) : nil
        )

        // Feeding metrics
        let breastMilkShare: Double?
        let formulaShare: Double?
        let mixedShare: Double?
        if bottleCount > 0 {
            if totalBottleMl > 0 {
                breastMilkShare = (bmBottleMl / totalBottleMl) * 100.0
                formulaShare = (formulaBottleMl / totalBottleMl) * 100.0
                mixedShare = (mixedBottleMl / totalBottleMl) * 100.0
            } else {
                let countDouble = Double(bottleCount)
                breastMilkShare = (Double(bmBottleCount) / countDouble) * 100.0
                formulaShare = (Double(formulaBottleCount) / countDouble) * 100.0
                mixedShare = (Double(mixedBottleCount) / countDouble) * 100.0
            }
        } else {
            breastMilkShare = nil
            formulaShare = nil
            mixedShare = nil
        }

        let totalNursingWeight = nursingLeftWeightSec + nursingRightWeightSec
        let nursingLeftShare: Double? = totalNursingWeight > 0 ? (nursingLeftWeightSec / totalNursingWeight) * 100.0 : nil
        let nursingRightShare: Double? = totalNursingWeight > 0 ? (nursingRightWeightSec / totalNursingWeight) * 100.0 : nil

        var feedGapSum = 0.0
        var feedGapCount = 0
        for (_, starts) in daytimeFeedStartsByDay where starts.count >= 2 {
            let sorted = starts.sorted()
            for index in 1 ..< sorted.count {
                let gapMinutes = sorted[index].timeIntervalSince(sorted[index - 1]) / 60.0
                if gapMinutes >= 20.0 && gapMinutes <= 480.0 {
                    feedGapSum += gapMinutes
                    feedGapCount += 1
                }
            }
        }

        let sortedFoods = foodCounts.sorted { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value > rhs.value }
            return lhs.key < rhs.key
        }
        let topFoods = sortedFoods.prefix(5).map { sentenceCaseFood($0.key) }

        let avgBreastMilkBottleOz = bmBottleOz / loggedDaysDouble
        let avgBreastMilkBottleMl = bmBottleMl / loggedDaysDouble

        let feedingMetrics = RhythmFeedingMetrics(
            avgBottleOzPerDay: totalBottleOz / loggedDaysDouble,
            avgBottleMlPerDay: totalBottleMl / loggedDaysDouble,
            avgBottlesPerDay: Double(bottleCount) / loggedDaysDouble,
            avgBottleSizeOz: bottleCount > 0 ? totalBottleOz / Double(bottleCount) : nil,
            avgBottleSizeMl: bottleCount > 0 ? totalBottleMl / Double(bottleCount) : nil,
            bottleCount: bottleCount,
            avgBreastMilkBottleOzPerDay: avgBreastMilkBottleOz,
            avgBreastMilkBottleMlPerDay: avgBreastMilkBottleMl,
            breastMilkSharePercent: breastMilkShare,
            formulaSharePercent: formulaShare,
            mixedSharePercent: mixedShare,
            avgNursingMinutesPerDay: totalNursingMinutes / loggedDaysDouble,
            avgNursingSessionsPerDay: Double(nursingCount) / loggedDaysDouble,
            avgNursingSessionMinutes: nursingCount > 0 ? totalNursingMinutes / Double(nursingCount) : nil,
            nursingCount: nursingCount,
            nursingLeftSharePercent: nursingLeftShare,
            nursingRightSharePercent: nursingRightShare,
            avgTotalFeedsPerDay: Double(bottleCount + nursingCount) / loggedDaysDouble,
            avgDaytimeFeedGapMinutes: feedGapCount > 0 ? feedGapSum / Double(feedGapCount) : nil,
            avgMealsPerDay: Double(mealCount) / loggedDaysDouble,
            mealCount: mealCount,
            distinctFoodCount: foodCounts.count,
            topFoods: topFoods,
            reactionNotesCount: reactionNotesCount
        )

        // Pumping metrics
        let avgPumpedOzPerDay = totalPumpedOz / loggedDaysDouble
        let avgPumpedMlPerDay = totalPumpedMl / loggedDaysDouble
        let hasNetBalance = pumpSessionCount > 0 && avgBreastMilkBottleMl > 0
        let totalPumpSideMl = pumpLeftYieldMl + pumpRightYieldMl
        let pumpBuckets: [RhythmPumpTimeOfDayBucket] = RhythmPumpTimeOfDayBucket.Slot.allCases
            .enumerated()
            .map { index, slot in
                let count = pumpSlotCounts[index]
                return RhythmPumpTimeOfDayBucket(
                    slot: slot,
                    sessionCount: count,
                    avgOz: count > 0 ? pumpSlotOz[index] / Double(count) : 0,
                    avgMl: count > 0 ? pumpSlotMl[index] / Double(count) : 0
                )
            }

        let pumpingMetrics = RhythmPumpingMetrics(
            sessionCount: pumpSessionCount,
            totalOz: totalPumpedOz,
            totalMl: totalPumpedMl,
            avgOzPerDay: avgPumpedOzPerDay,
            avgMlPerDay: avgPumpedMlPerDay,
            avgSessionsPerDay: Double(pumpSessionCount) / loggedDaysDouble,
            avgPerSessionOz: pumpSessionCount > 0 ? totalPumpedOz / Double(pumpSessionCount) : nil,
            avgPerSessionMl: pumpSessionCount > 0 ? totalPumpedMl / Double(pumpSessionCount) : nil,
            avgDurationMinutes: pumpDurationCount > 0 ? pumpDurationSum / Double(pumpDurationCount) : nil,
            netBreastMilkBalanceOzPerDay: hasNetBalance ? (avgPumpedOzPerDay - avgBreastMilkBottleOz) : nil,
            netBreastMilkBalanceMlPerDay: hasNetBalance ? (avgPumpedMlPerDay - avgBreastMilkBottleMl) : nil,
            leftYieldSharePercent: totalPumpSideMl > 0 ? (pumpLeftYieldMl / totalPumpSideMl) * 100.0 : nil,
            rightYieldSharePercent: totalPumpSideMl > 0 ? (pumpRightYieldMl / totalPumpSideMl) * 100.0 : nil,
            timeOfDayBuckets: pumpBuckets
        )

        // Diaper metrics (deterministic tie-breaking via canonical CaseIterable order)
        let mostCommonConsistency: PoopConsistency? = PoopConsistency.allCases
            .compactMap { consistency in poopConsistencyCounts[consistency].map { (consistency, $0) } }
            .max { lhs, rhs in lhs.1 < rhs.1 }?
            .0
        let mostCommonColor: PoopColor? = PoopColor.allCases
            .compactMap { color in poopColorCounts[color].map { (color, $0) } }
            .max { lhs, rhs in lhs.1 < rhs.1 }?
            .0

        let diaperMetrics = RhythmDiaperMetrics(
            totalCount: diaperTotalCount,
            wetCount: diaperWetCount,
            dirtyCount: diaperDirtyCount,
            bothCount: diaperBothCount,
            rashCount: diaperRashCount,
            avgTotalPerDay: Double(diaperTotalCount) / loggedDaysDouble,
            avgWetPerDay: Double(diaperWetCount) / loggedDaysDouble,
            avgDirtyPerDay: Double(diaperDirtyCount) / loggedDaysDouble,
            avgDaysPerPoop: diaperDirtyCount > 0 ? loggedDaysDouble / Double(diaperDirtyCount) : nil,
            mostCommonPoopConsistency: mostCommonConsistency,
            mostCommonPoopColor: mostCommonColor
        )

        // Health metrics
        let vitaminDDays = vitaminDDayIndices.count
        let vitaminDAdherence = min(100.0, (Double(vitaminDDays) / loggedDaysDouble) * 100.0)
        let otherMeds = otherMedStats
            .map { key, value in
                RhythmMedicationSummary(
                    id: key,
                    name: value.name,
                    daysLogged: value.days.count,
                    totalDoses: value.doses
                )
            }
            .sorted { lhs, rhs in
                if lhs.totalDoses != rhs.totalDoses { return lhs.totalDoses > rhs.totalDoses }
                if lhs.daysLogged != rhs.daysLogged { return lhs.daysLogged > rhs.daysLogged }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
            .prefix(4)

        let healthMetrics = RhythmHealthMetrics(
            vitaminDDaysLogged: vitaminDDays,
            vitaminDAdherencePercent: vitaminDAdherence,
            totalMedicineCount: totalMedicineCount,
            otherMedications: Array(otherMeds),
            bathCount: bathCount,
            avgBathsPerWeek: (Double(bathCount) / loggedDaysDouble) * 7.0
        )

        return WindowAggregateResult(
            totalCalendarDays: dayCount,
            loggedDayCount: loggedDayCount,
            excludedIncompleteToday: excludedIncompleteToday,
            isTodayOnly: isTodayOnly,
            sleep: sleepMetrics,
            feeding: feedingMetrics,
            pumping: pumpingMetrics,
            diaper: diaperMetrics,
            health: healthMetrics,
            trendBuckets: trendBuckets
        )
    }

    // MARK: - Trend Bucket Construction

    private static func makeTrendBuckets(
        period: RhythmPeriod,
        dayDates: [Date],
        dayTimestamps: [TimeInterval],
        days: [DayAccumulator],
        todayIdx: Int?,
        todayTs: TimeInterval,
        calendar: Calendar,
        timeZone: TimeZone
    ) -> [RhythmTrendBucket] {
        let dayCount = days.count

        switch period {
        case .week, .month:
            let isoFormatter = DateFormatter()
            isoFormatter.locale = posixLocale
            isoFormatter.calendar = calendar
            isoFormatter.timeZone = timeZone
            isoFormatter.dateFormat = "yyyy-MM-dd"

            let weekdayFormatter = DateFormatter()
            weekdayFormatter.locale = posixLocale
            weekdayFormatter.calendar = calendar
            weekdayFormatter.timeZone = timeZone
            weekdayFormatter.dateFormat = "EEE"

            let detailFormatter = DateFormatter()
            detailFormatter.locale = posixLocale
            detailFormatter.calendar = calendar
            detailFormatter.timeZone = timeZone
            detailFormatter.dateFormat = "EEE, MMM d"

            var buckets: [RhythmTrendBucket] = []
            buckets.reserveCapacity(dayCount)

            for idx in 0 ..< dayCount {
                let date = dayDates[idx]
                let day = days[idx]
                let isToday = (todayIdx == idx)
                let label: String
                let axisLabel: String?

                if period == .week {
                    let shortWeekday = weekdayFormatter.string(from: date)
                    label = shortWeekday
                    axisLabel = shortWeekday
                } else {
                    let dayNumber = calendar.component(.day, from: date)
                    label = "\(dayNumber)"
                    axisLabel = (dayNumber == 1 || dayNumber == 8 || dayNumber == 15 || dayNumber == 22 || dayNumber == 29)
                        ? "\(dayNumber)"
                        : nil
                }

                buckets.append(
                    RhythmTrendBucket(
                        id: isoFormatter.string(from: date),
                        label: label,
                        axisLabel: axisLabel,
                        detailTitle: detailFormatter.string(from: date),
                        startDate: date,
                        loggedDayCount: day.hasActivity ? 1 : 0,
                        isIncompleteToday: isToday,
                        totalSleepMinutes: day.napSleepMinutes + day.nightSleepMinutes,
                        napSleepMinutes: day.napSleepMinutes,
                        nightSleepMinutes: day.nightSleepMinutes,
                        bottleOz: day.bottleOz,
                        bottleMl: day.bottleMl,
                        breastMilkBottleOz: day.breastMilkBottleOz,
                        breastMilkBottleMl: day.breastMilkBottleMl,
                        formulaBottleOz: day.formulaBottleOz,
                        formulaBottleMl: day.formulaBottleMl,
                        nursingMinutes: day.nursingMinutes,
                        pumpedOz: day.pumpedOz,
                        pumpedMl: day.pumpedMl,
                        wetDiapers: Double(day.wetDiapers),
                        dirtyDiapers: Double(day.dirtyDiapers),
                        meals: Double(day.meals)
                    )
                )
            }
            return buckets

        case .year:
            let year = calendar.component(.year, from: dayDates[0])
            var monthDayIndices = Array(repeating: [Int](), count: 12)
            for idx in 0 ..< dayCount {
                let month = calendar.component(.month, from: dayDates[idx])
                if month >= 1 && month <= 12 {
                    monthDayIndices[month - 1].append(idx)
                }
            }

            var buckets: [RhythmTrendBucket] = []
            buckets.reserveCapacity(12)

            for monthZeroBased in 0 ..< 12 {
                let monthNumber = monthZeroBased + 1
                let monthStart = calendar.date(from: DateComponents(year: year, month: monthNumber, day: 1))
                    ?? dayDates[0]
                let id = String(format: "%04d-%02d", year, monthNumber)
                let indices = monthDayIndices[monthZeroBased]

                var completedIndices: [Int] = []
                var monthTodayIdx: Int?
                for idx in indices {
                    if todayIdx == idx {
                        if days[idx].hasActivity {
                            monthTodayIdx = idx
                        }
                    } else if dayTimestamps[idx] < todayTs && days[idx].hasActivity {
                        completedIndices.append(idx)
                    }
                }

                let selectedIndices: [Int]
                let isIncompleteToday: Bool
                if !completedIndices.isEmpty {
                    selectedIndices = completedIndices
                    isIncompleteToday = false
                } else if let mToday = monthTodayIdx {
                    selectedIndices = [mToday]
                    isIncompleteToday = true
                } else {
                    selectedIndices = []
                    isIncompleteToday = false
                }

                var napSleep = 0.0
                var nightSleep = 0.0
                var bottleOz = 0.0
                var bottleMl = 0.0
                var bmOz = 0.0
                var bmMl = 0.0
                var formulaOz = 0.0
                var formulaMl = 0.0
                var nursingMins = 0.0
                var pumpedOz = 0.0
                var pumpedMl = 0.0
                var wet = 0.0
                var dirty = 0.0
                var meals = 0.0

                for idx in selectedIndices {
                    let d = days[idx]
                    napSleep += d.napSleepMinutes
                    nightSleep += d.nightSleepMinutes
                    bottleOz += d.bottleOz
                    bottleMl += d.bottleMl
                    bmOz += d.breastMilkBottleOz
                    bmMl += d.breastMilkBottleMl
                    formulaOz += d.formulaBottleOz
                    formulaMl += d.formulaBottleMl
                    nursingMins += d.nursingMinutes
                    pumpedOz += d.pumpedOz
                    pumpedMl += d.pumpedMl
                    wet += Double(d.wetDiapers)
                    dirty += Double(d.dirtyDiapers)
                    meals += Double(d.meals)
                }

                let divisor = selectedIndices.isEmpty ? 1.0 : Double(selectedIndices.count)
                buckets.append(
                    RhythmTrendBucket(
                        id: id,
                        label: monthShortNames[monthZeroBased],
                        axisLabel: monthInitials[monthZeroBased],
                        detailTitle: "\(monthFullNames[monthZeroBased]) \(year)",
                        startDate: monthStart,
                        loggedDayCount: selectedIndices.count,
                        isIncompleteToday: isIncompleteToday,
                        totalSleepMinutes: (napSleep + nightSleep) / divisor,
                        napSleepMinutes: napSleep / divisor,
                        nightSleepMinutes: nightSleep / divisor,
                        bottleOz: bottleOz / divisor,
                        bottleMl: bottleMl / divisor,
                        breastMilkBottleOz: bmOz / divisor,
                        breastMilkBottleMl: bmMl / divisor,
                        formulaBottleOz: formulaOz / divisor,
                        formulaBottleMl: formulaMl / divisor,
                        nursingMinutes: nursingMins / divisor,
                        pumpedOz: pumpedOz / divisor,
                        pumpedMl: pumpedMl / divisor,
                        wetDiapers: wet / divisor,
                        dirtyDiapers: dirty / divisor,
                        meals: meals / divisor
                    )
                )
            }
            return buckets
        }
    }

    // MARK: - Math & Parsing Helpers

    static func circularMeanMinutes(_ minutesList: [Double]) -> Int? {
        guard !minutesList.isEmpty else { return nil }
        var sumSin = 0.0
        var sumCos = 0.0
        let twoPi = 2.0 * Double.pi
        for minutes in minutesList {
            let rem = minutes.truncatingRemainder(dividingBy: 1440.0)
            let normalized = rem < 0 ? rem + 1440.0 : rem
            let theta = (normalized / 1440.0) * twoPi
            sumSin += sin(theta)
            sumCos += cos(theta)
        }
        guard hypot(sumSin, sumCos) >= 1e-6 else { return nil }
        var angle = atan2(sumSin, sumCos)
        if angle < 0 {
            angle += twoPi
        }
        let rounded = Int(((angle / twoPi) * 1440.0).rounded()) % 1440
        return rounded < 0 ? rounded + 1440 : rounded
    }

    private static func resolvedNursingDurationMinutes(event: EventDTO, meta: FeedingMetadata) -> Double {
        if let durationMinutes = meta.durationMinutes, durationMinutes > 0 {
            return durationMinutes
        }
        let sideSeconds = (meta.leftDurationSeconds ?? 0) + (meta.rightDurationSeconds ?? 0)
        if sideSeconds > 0 {
            return Double(sideSeconds) / 60.0
        }
        if let endedAt = event.endedAt {
            let wall = endedAt.timeIntervalSince(event.startedAt) / 60.0
            if wall > 0 {
                return wall
            }
        }
        return 0
    }

    private static func resolvedPumpAmountMl(meta: PumpMetadata) -> Double {
        if let amountMl = meta.amountMl {
            return max(0, amountMl)
        }
        return max(0, (meta.leftAmountMl ?? 0) + (meta.rightAmountMl ?? 0))
    }

    private static func resolvedPumpDurationMinutes(event: EventDTO, meta: PumpMetadata) -> Double? {
        if let explicit = meta.durationMinutes {
            return explicit > 0 ? explicit : nil
        }
        if let endedAt = event.endedAt {
            let wall = endedAt.timeIntervalSince(event.startedAt) / 60.0
            if wall > 0 {
                return wall
            }
        }
        let maxSideSec = max(meta.leftDurationSeconds ?? 0, meta.rightDurationSeconds ?? 0)
        if maxSideSec > 0 {
            return Double(maxSideSec) / 60.0
        }
        return nil
    }

    private static func isVitaminD(name: String) -> Bool {
        let cleaned = name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: ".", with: "")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")

        guard !cleaned.isEmpty else { return false }
        if cleaned == "vitd" || cleaned == "vitd3" {
            return true
        }
        for prefix in ["vitamin d", "vit d"] {
            if let range = cleaned.range(of: prefix) {
                let beforeOk = range.lowerBound == cleaned.startIndex
                    || cleaned[cleaned.index(before: range.lowerBound)] == " "
                let afterOk: Bool = {
                    if range.upperBound == cleaned.endIndex { return true }
                    let nextChar = cleaned[range.upperBound]
                    return nextChar == " " || nextChar == "3" || nextChar == "-" || nextChar == "/"
                }()
                if beforeOk && afterOk {
                    return true
                }
            }
        }
        return false
    }

    private static func parseFoods(from note: String) -> [String] {
        let separators = CharacterSet(charactersIn: ",;\n/+&")
        let trimChars = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-•*:()[]\"'.!"))
        let roughTokens = note.components(separatedBy: separators)

        var results: [String] = []
        for rawToken in roughTokens {
            // Also split on standalone " and " (case-insensitive)
            let subTokens = splitOnStandaloneAnd(rawToken)
            for sub in subTokens {
                var token = sub.trimmingCharacters(in: trimChars)
                if token.lowercased().hasPrefix("and ") {
                    token = String(token.dropFirst(4)).trimmingCharacters(in: trimChars)
                }
                let collapsed = token
                    .split(whereSeparator: \.isWhitespace)
                    .joined(separator: " ")
                    .lowercased()
                guard collapsed.count >= 2, collapsed.count <= 48 else { continue }
                guard collapsed.contains(where: \.isLetter) else { continue }
                if reactionKeywords.contains(where: { collapsed.contains($0) }) {
                    continue
                }
                results.append(collapsed)
            }
        }
        return results
    }

    private static func splitOnStandaloneAnd(_ text: String) -> [String] {
        let words = text.split(whereSeparator: \.isWhitespace)
        guard words.count >= 3 else { return [text] }
        var segments: [String] = []
        var current: [Substring] = []
        for word in words {
            if word.lowercased() == "and" {
                if !current.isEmpty {
                    segments.append(current.joined(separator: " "))
                    current.removeAll(keepingCapacity: true)
                }
            } else {
                current.append(word)
            }
        }
        if !current.isEmpty {
            segments.append(current.joined(separator: " "))
        }
        return segments
    }

    private static func sentenceCaseFood(_ normalized: String) -> String {
        guard let first = normalized.first else { return normalized }
        return String(first).uppercased() + normalized.dropFirst()
    }
}
