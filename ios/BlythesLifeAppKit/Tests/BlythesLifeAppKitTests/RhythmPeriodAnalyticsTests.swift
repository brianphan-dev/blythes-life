import BlythesLifeCore
import BlythesLifeShared
import Foundation
import Testing

// MARK: - Test Helpers

private let testTZId = SampleSeedData.defaultTimeZoneIdentifier
private let testTZ = TimeZone(identifier: testTZId)!
private let testProfileId = SampleSeedData.profileId
private let testUserId = SampleSeedData.ownerUserId

private func makeDate(
    year: Int = 2026,
    month: Int = 11,
    day: Int,
    hour: Int = 0,
    minute: Int = 0,
    second: Int = 0,
    timeZone: TimeZone = testTZ
) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar.date(
        from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
    )!
}

private func makeEvent(
    id: UUID = UUID(),
    type: EventType,
    startedAt: Date,
    endedAt: Date? = nil,
    notes: String? = nil,
    metadata: EventMetadata,
    deletedAt: Date? = nil
) -> EventDTO {
    EventDTO(
        id: id,
        profileId: testProfileId,
        eventType: type,
        startedAt: startedAt,
        endedAt: endedAt,
        timezone: testTZId,
        notes: notes,
        metadata: metadata,
        source: .manual,
        createdBy: testUserId,
        updatedBy: testUserId,
        createdAt: startedAt,
        updatedAt: startedAt,
        deletedAt: deletedAt
    )
}

private func containsEmoji(_ text: String) -> Bool {
    for scalar in text.unicodeScalars {
        if scalar.properties.isEmojiPresentation {
            return true
        }
        if scalar.properties.isEmoji && !scalar.isASCII && scalar.value >= 0x2600 {
            return true
        }
    }
    return false
}

// MARK: - FormattingHelpers Period & Delta Tests

@Suite("FormattingHelpers Period & Deltas")
struct FormattingHelpersPeriodTests {
    @Test("formatMonthYear, formatYear, formatPercent, and signed delta helpers")
    func periodAndDeltaFormatters() {
        let nov14 = makeDate(year: 2026, month: 11, day: 14, hour: 12)
        #expect(FormattingHelpers.formatMonthYear(nov14, timeZone: testTZ) == "November 2026")
        #expect(FormattingHelpers.formatYear(nov14, timeZone: testTZ) == "2026")

        // Signed duration delta
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: 0.4) == nil)
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: -0.4) == nil)
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: 35) == "+35m")
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: -70) == "-1h 10m")
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: 125) == "+2h 5m")
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: 60) == "+1h")
        #expect(FormattingHelpers.formatSignedDurationDelta(minutes: .nan) == nil)

        // Signed amount delta
        #expect(FormattingHelpers.formatSignedAmountDelta(0.04, unit: .oz) == nil)
        #expect(FormattingHelpers.formatSignedAmountDelta(-0.04, unit: .oz) == nil)
        #expect(FormattingHelpers.formatSignedAmountDelta(1.44, unit: .oz) == "+1.4 oz")
        #expect(FormattingHelpers.formatSignedAmountDelta(-2.0, unit: .oz) == "-2 oz")
        #expect(FormattingHelpers.formatSignedAmountDelta(0.4, unit: .ml) == nil)
        #expect(FormattingHelpers.formatSignedAmountDelta(-24.8, unit: .ml) == "-25 mL")
        #expect(FormattingHelpers.formatSignedAmountDelta(30.2, unit: .ml) == "+30 mL")

        // Signed count delta
        #expect(FormattingHelpers.formatSignedCountDelta(0.04) == nil)
        #expect(FormattingHelpers.formatSignedCountDelta(-0.04) == nil)
        #expect(FormattingHelpers.formatSignedCountDelta(0.8) == "+0.8/d")
        #expect(FormattingHelpers.formatSignedCountDelta(-1.2) == "-1.2/d")
        #expect(FormattingHelpers.formatSignedCountDelta(1.0) == "+1/d")

        // Percent
        #expect(FormattingHelpers.formatPercent(71.6) == "72%")
        #expect(FormattingHelpers.formatPercent(0) == "0%")
        #expect(FormattingHelpers.formatPercent(100) == "100%")
    }
}

// MARK: - RhythmPeriodAnalytics Tests

@Suite("RhythmPeriodAnalytics")
struct RhythmPeriodAnalyticsTests {
    @Test("Incomplete Today exclusion, tracking gaps, deleted/open filtering, and single-day Today fallback")
    func incompleteTodayAndTrackingGaps() throws {
        // Week: Nov 22..28 (now = Nov 28 at 10:00 AM)
        let now = makeDate(day: 28, hour: 10, minute: 0)

        // Log bottles on 4 completed days (Nov 22, 23, 25, 27 — skipping Nov 24 & 26)
        // Plus an incomplete bottle on Today (Nov 28), a deleted bottle, and an open live sleep.
        let events: [EventDTO] = [
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 22, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 20))
            ),
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 23, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 24))
            ),
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 25, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 16))
            ),
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 27, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 20))
            ),
            // Incomplete Today (should be excluded from averages, but shown on Today's trend bar!)
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 28, hour: 8),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 4))
            ),
            // Deleted event on gap day Nov 24 (must be ignored)
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 24, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 99)),
                deletedAt: makeDate(day: 24, hour: 10)
            ),
            // Open live sleep on gap day Nov 26 (must be ignored)
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 26, hour: 13),
                endedAt: nil,
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            ),
            // Open live nursing timer on Nov 26 (must be ignored)
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 26, hour: 11),
                endedAt: nil,
                metadata: .feeding(FeedingMetadata(method: .breast, isTimerActive: true))
            ),
            // Open live pump timer on Nov 26 (must be ignored)
            makeEvent(
                type: .pump,
                startedAt: makeDate(day: 26, hour: 12),
                endedAt: nil,
                metadata: .pump(PumpMetadata(amountMl: nil, side: .both, isTimerActive: true))
            )
        ]

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .week,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )

        #expect(summary.rangeTitle == "Nov 22 – 28")
        #expect(summary.totalCalendarDays == 7)
        #expect(summary.loggedDayCount == 4)
        #expect(summary.excludedIncompleteToday == true)
        #expect(summary.isTodayOnly == false)
        #expect(summary.coverageCaption == "Avg / day · 4 completed days (excl. today)")

        // (20 + 24 + 16 + 20) / 4 logged completed days = 20.0 oz/day (NOT /7 and NOT including Today's 4 oz)
        #expect(abs(summary.feeding.avgBottleOzPerDay - 20.0) < 0.01)
        #expect(summary.feeding.bottleCount == 4)

        // Trend buckets: 7 days; Today's bar is populated with 4 oz and marked isIncompleteToday = true.
        #expect(summary.trendBuckets.count == 7)
        let todayBucket = try #require(summary.trendBuckets.last)
        #expect(todayBucket.isIncompleteToday == true)
        #expect(todayBucket.loggedDayCount == 1)
        #expect(abs(todayBucket.bottleOz - 4.0) < 0.01)

        // Gap days (Nov 24 index 2, Nov 26 index 4) have 0 logged days and 0 values
        #expect(summary.trendBuckets[2].loggedDayCount == 0)
        #expect(summary.trendBuckets[4].loggedDayCount == 0)
        #expect(summary.trendBuckets.allSatisfy { $0.axisLabel != nil })

        // Single-day Today fallback when NO earlier days exist
        let todayOnlyEvents = [
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 28, hour: 8),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 5.5))
            )
        ]
        let todayOnly = RhythmPeriodAnalytics.summarize(
            events: todayOnlyEvents,
            period: .week,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )
        #expect(todayOnly.loggedDayCount == 1)
        #expect(todayOnly.excludedIncompleteToday == false)
        #expect(todayOnly.isTodayOnly == true)
        #expect(todayOnly.coverageCaption == "Today so far")
        #expect(abs(todayOnly.feeding.avgBottleOzPerDay - 5.5) < 0.01)

        // Completely empty period
        let empty = RhythmPeriodAnalytics.summarize(
            events: [],
            period: .week,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )
        #expect(empty.loggedDayCount == 0)
        #expect(empty.coverageCaption == "No entries logged in this period")
        #expect(empty.sleep.avgLongestNightStretchMinutes == nil)
        #expect(empty.sleep.deltaTotalMinutesPerDay == nil)
    }

    @Test("Sleep metrics: midnight clipping, +8h night-key grouping, wakings <5m ignored, circular bedtime across midnight, wake windows")
    func sleepMetricsAndCircularMean() throws {
        // Past week Nov 15..21 (now = Nov 28, so all days in Nov 15..21 are completed).
        let now = makeDate(day: 28, hour: 12)
        let anchor = makeDate(day: 21, hour: 12)

        // 2 logged days: Nov 19 and Nov 20.
        // Night keyed to Nov 19 (started Nov 18 11:45 PM = 1425m -> +8h = Nov 19 7:45 AM -> Nov 19):
        //   Seg 1: Nov 18 23:45 – Nov 19 03:45 (240m; clipped on Nov 19 = 225m from 00:00..03:45)
        //   Micro-stir 3m gap (<5m -> NOT a waking!)
        //   Seg 2: Nov 19 03:48 – Nov 19 04:48 (60m; on Nov 19)
        //   Waking 22m gap (>=5m -> 1 waking!)
        //   Seg 3: Nov 19 05:10 – Nov 19 07:00 (110m; on Nov 19)
        //   Night 1 longest stretch = 240m, wakings = 1, bedtime = 23:45 (1425m), wake = 07:00 (420m).
        //
        // Daytime Nov 19:
        //   Nap 1: 09:30 – 11:00 (90m) -> wake window from 07:00 = 150m
        //   Short 15m gap (<30m -> excluded from wake windows)
        //   Nap 2: 11:15 – 11:45 (30m)
        //   Nap 3: 14:45 – 16:15 (90m) -> wake window from 11:45 = 180m
        //   Daytime naps on Nov 19 = 3 naps, total nap = 210m.
        //
        // Night keyed to Nov 20 (started Nov 20 00:15 AM = 15m -> +8h = Nov 20 08:15 AM -> Nov 20):
        //   (Gap from Nov 19 16:15 to Nov 20 00:15 = 480m = 8h -> valid boundary wake window!)
        //   Seg 1: Nov 20 00:15 – Nov 20 06:30 (375m; unbroken, 0 wakings, bedtime = 00:15 = 15m, wake = 06:30 = 390m)
        //
        // Daytime Nov 20:
        //   Nap 1: 09:00 – 10:30 (90m) -> wake window from 06:30 = 150m
        //   No evening bedtime logged (10h gap if another sleep existed would be >8h and excluded).
        let events: [EventDTO] = [
            // Night 1 (keyed to Nov 19)
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 18, hour: 23, minute: 45),
                endedAt: makeDate(day: 19, hour: 3, minute: 45),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ),
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 19, hour: 3, minute: 48),
                endedAt: makeDate(day: 19, hour: 4, minute: 48),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ),
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 19, hour: 5, minute: 10),
                endedAt: makeDate(day: 19, hour: 7, minute: 0),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ),
            // Naps Nov 19
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 19, hour: 9, minute: 30),
                endedAt: makeDate(day: 19, hour: 11, minute: 0),
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            ),
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 19, hour: 11, minute: 15),
                endedAt: makeDate(day: 19, hour: 11, minute: 45),
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            ),
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 19, hour: 14, minute: 45),
                endedAt: makeDate(day: 19, hour: 16, minute: 15),
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            ),
            // Night 2 (keyed to Nov 20, starts 12:15 AM)
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 20, hour: 0, minute: 15),
                endedAt: makeDate(day: 20, hour: 6, minute: 30),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ),
            // Nap Nov 20
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 20, hour: 9, minute: 0),
                endedAt: makeDate(day: 20, hour: 10, minute: 30),
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            )
        ]

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )

        // Note: Nov 18 23:45–24:00 clips 15m into Nov 18! So 3 logged days exist in Nov 15..21: Nov 18, Nov 19, Nov 20.
        #expect(summary.loggedDayCount == 3)
        // Clipped night sleep: Nov 18 (15m) + Nov 19 (225 + 60 + 110 = 395m) + Nov 20 (375m) = 785m total -> avg = 785 / 3
        #expect(abs(summary.sleep.avgNightMinutesPerDay - (785.0 / 3.0)) < 0.01)
        // Day sleep (naps): Nov 19 (210m) + Nov 20 (90m) = 300m -> avg = 100m/day across 3 logged days
        #expect(abs(summary.sleep.avgDayMinutesPerDay - 100.0) < 0.01)
        #expect(abs(summary.sleep.avgTotalMinutesPerDay - (1085.0 / 3.0)) < 0.01)

        // 4 naps total -> avgNapsPerDay = 4/3, avgNapLengthMinutes = 300/4 = 75m
        #expect(abs(summary.sleep.avgNapsPerDay - (4.0 / 3.0)) < 0.01)
        #expect(abs((summary.sleep.avgNapLengthMinutes ?? 0) - 75.0) < 0.01)

        // Night-key grouping: 2 tracked nights (Nov 19 and Nov 20)
        #expect(summary.sleep.trackedNightsCount == 2)
        // Longest stretches: 240m and 375m -> avg = 307.5m, best = 375m
        #expect(abs((summary.sleep.avgLongestNightStretchMinutes ?? 0) - 307.5) < 0.01)
        #expect(abs((summary.sleep.bestNightStretchMinutes ?? 0) - 375.0) < 0.01)
        // Wakings: Night 1 had 1 waking (3m gap ignored, 22m gap counted), Night 2 had 0 -> avg = 0.5
        #expect(abs((summary.sleep.avgNightWakingsPerNight ?? -1) - 0.5) < 0.01)

        // Circular mean bedtime: 23:45 (1425m) and 00:15 (15m) -> exact midnight 0 (12:00 AM)!
        #expect(summary.sleep.typicalBedtimeMinutes == 0)
        // Circular mean wake-up: 07:00 (420m) and 06:30 (390m) -> 06:45 (405m)
        #expect(summary.sleep.typicalWakeUpMinutes == 405)

        // Wake windows (night-to-night waking 22m ignored, <30m 15m nap gap ignored):
        // 150m (07:00->09:30), 180m (11:45->14:45), 480m (16:15->00:15), 150m (06:30->09:00)
        // Average = (150 + 180 + 480 + 150) / 4 = 240m
        #expect(abs((summary.sleep.avgWakeWindowMinutes ?? 0) - 240.0) < 0.01)
    }

    @Test("Sleep night-key handles early evening 5:30 PM bedtime grouped with 2:00 AM segment on same morning")
    func earlyBedtimeNightKeyGrouping() {
        let now = makeDate(day: 28, hour: 12)
        let anchor = makeDate(day: 21, hour: 12)

        // Bedtime 5:30 PM on Nov 19 (+8h = 1:30 AM Nov 20) + waking + 2:00 AM–6:30 AM on Nov 20 (+8h = 10:00 AM Nov 20)
        let events: [EventDTO] = [
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 19, hour: 17, minute: 30),
                endedAt: makeDate(day: 20, hour: 1, minute: 30),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ),
            makeEvent(
                type: .sleep,
                startedAt: makeDate(day: 20, hour: 2, minute: 0),
                endedAt: makeDate(day: 20, hour: 6, minute: 30),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            )
        ]

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )

        #expect(summary.sleep.trackedNightsCount == 1)
        #expect(abs((summary.sleep.avgLongestNightStretchMinutes ?? 0) - 480.0) < 0.01)
        #expect(abs((summary.sleep.avgNightWakingsPerNight ?? -1) - 1.0) < 0.01)
        #expect(summary.sleep.typicalBedtimeMinutes == 17 * 60 + 30)
        #expect(summary.sleep.typicalWakeUpMinutes == 6 * 60 + 30)
    }

    @Test("Feeding metrics: bottles, BM/Formula/Mixed split, nursing L/R share, daytime feed gaps, solids & reactions")
    func feedingAndSolidsMetrics() {
        let now = makeDate(day: 28, hour: 12)
        let anchor = makeDate(day: 21, hour: 12)

        // 2 logged days: Nov 20 and Nov 21.
        let events: [EventDTO] = [
            // Night feed at 2:00 AM (outside 6a-9p -> excluded from daytime feed gaps)
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 2, minute: 0),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 4))
            ),
            // 7:00 AM Bottle: 4 oz breast milk
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 7, minute: 0),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 4))
            ),
            // 7:10 AM top-up (10m gap < 20m -> excluded from daytime feed gaps!)
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 7, minute: 10),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .mixed, amountOz: 2))
            ),
            // 10:10 AM Nursing (180m gap from 7:10 AM): 15m left (900s), 5m right (300s) -> 20m
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 10, minute: 10),
                endedAt: makeDate(day: 20, hour: 10, minute: 30),
                metadata: .feeding(FeedingMetadata(
                    method: .breast,
                    substance: .breastMilk,
                    side: .both,
                    durationMinutes: 20,
                    leftDurationSeconds: 900,
                    rightDurationSeconds: 300
                ))
            ),
            // 1:10 PM Bottle (180m gap from 10:10 AM): 6 oz formula
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 13, minute: 10),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 6))
            ),
            // Day 2 (Nov 21):
            // 8:00 AM Bottle: 4 oz formula
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 21, hour: 8, minute: 0),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 4))
            ),
            // 12:00 PM Nursing (240m gap from 8:00 AM): fallback to side = .right, 10m (600s)
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 21, hour: 12, minute: 0),
                metadata: .feeding(FeedingMetadata(
                    method: .breast,
                    substance: .breastMilk,
                    side: .right,
                    durationMinutes: 10
                ))
            ),
            // Meals with food parsing & reaction detection
            makeEvent(
                type: .meal,
                startedAt: makeDate(day: 20, hour: 8, minute: 30),
                notes: "Oatmeal, banana, and peanut butter",
                metadata: .meal(MealMetadata(mealSlot: .breakfast, portionEaten: .most))
            ),
            makeEvent(
                type: .meal,
                startedAt: makeDate(day: 20, hour: 12, minute: 30),
                notes: "Avocado & sweet potato; banana",
                metadata: .meal(MealMetadata(mealSlot: .lunch, portionEaten: .some))
            ),
            makeEvent(
                type: .meal,
                startedAt: makeDate(day: 20, hour: 17, minute: 30),
                notes: "Egg, avocado, mild RASH on cheek",
                metadata: .meal(MealMetadata(mealSlot: .dinner, portionEaten: .some))
            ),
            makeEvent(
                type: .meal,
                startedAt: makeDate(day: 21, hour: 8, minute: 30),
                notes: "oatmeal + berries, peas; possible allergy",
                metadata: .meal(MealMetadata(mealSlot: .breakfast, portionEaten: .most))
            )
        ]

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )

        #expect(summary.loggedDayCount == 2)
        // Bottles: 4 + 4 + 2 + 6 + 4 = 20 oz across 5 bottles on 2 logged days
        #expect(summary.feeding.bottleCount == 5)
        #expect(abs(summary.feeding.avgBottleOzPerDay - 10.0) < 0.01)
        #expect(abs(summary.feeding.avgBottlesPerDay - 2.5) < 0.01)
        #expect(abs((summary.feeding.avgBottleSizeOz ?? 0) - 4.0) < 0.01)
        // BM = 8 oz (40%), Formula = 10 oz (50%), Mixed = 2 oz (10%)
        #expect(abs(summary.feeding.avgBreastMilkBottleOzPerDay - 4.0) < 0.01)
        #expect(abs((summary.feeding.breastMilkSharePercent ?? 0) - 40.0) < 0.2)
        #expect(abs((summary.feeding.formulaSharePercent ?? 0) - 50.0) < 0.2)
        #expect(abs((summary.feeding.mixedSharePercent ?? 0) - 10.0) < 0.2)
        let shareSum = (summary.feeding.breastMilkSharePercent ?? 0)
            + (summary.feeding.formulaSharePercent ?? 0)
            + (summary.feeding.mixedSharePercent ?? 0)
        #expect(abs(shareSum - 100.0) < 0.01)

        // Nursing: 20m + 10m = 30m over 2 sessions on 2 logged days -> 15m/day, 1 session/day, 15m/session
        #expect(summary.feeding.nursingCount == 2)
        #expect(abs(summary.feeding.avgNursingMinutesPerDay - 15.0) < 0.01)
        #expect(abs(summary.feeding.avgNursingSessionsPerDay - 1.0) < 0.01)
        #expect(abs((summary.feeding.avgNursingSessionMinutes ?? 0) - 15.0) < 0.01)
        // Left = 900s, Right = 300s + 600s = 900s -> 50% / 50%
        #expect(abs((summary.feeding.nursingLeftSharePercent ?? 0) - 50.0) < 0.01)
        #expect(abs((summary.feeding.nursingRightSharePercent ?? 0) - 50.0) < 0.01)

        // Combined feeds: (5 bottles + 2 nursing) / 2 days = 3.5/day
        #expect(abs(summary.feeding.avgTotalFeedsPerDay - 3.5) < 0.01)
        // Daytime feed gaps (6a-9p, 20m..8h): 180m (7:10->10:10), 180m (10:10->13:10), 240m (8:00->12:00) -> avg 200m
        #expect(abs((summary.feeding.avgDaytimeFeedGapMinutes ?? 0) - 200.0) < 0.01)

        // Solids: 4 meals / 2 days = 2.0/day
        // Foods: oatmeal(2), banana(2), avocado(2), peanut butter(1), sweet potato(1), egg(1), berries(1), peas(1) -> 8 distinct!
        // Reaction notes: "mild RASH on cheek", "possible allergy" -> 2!
        #expect(summary.feeding.mealCount == 4)
        #expect(abs(summary.feeding.avgMealsPerDay - 2.0) < 0.01)
        #expect(summary.feeding.distinctFoodCount == 8)
        #expect(summary.feeding.topFoods.count == 5)
        #expect(Array(summary.feeding.topFoods.prefix(3)) == ["Avocado", "Banana", "Oatmeal"])
        #expect(summary.feeding.reactionNotesCount == 2)
    }

    @Test("Pumping metrics: daily avg, avg/session, duration, surplus & deficit vs BM bottles, L/R split, 4 time-of-day slots")
    func pumpingMetricsSurplusAndDeficit() {
        let now = makeDate(day: 28, hour: 12)
        let anchor = makeDate(day: 21, hour: 12)

        // 2 logged days (Nov 20, Nov 21)
        // Pumps:
        //   Nov 20 03:00 (.early): 6 oz (L 3.6, R 2.4), 20m
        //   Nov 20 09:00 (.morning): 5 oz (L 3.0, R 2.0), 15m
        //   Nov 21 08:30 (.morning): 3 oz (L 1.8, R 1.2), 25m
        //   Nov 21 20:00 (.evening): 4 oz (no split), 0m (ignored from avgDuration)
        // Total pumped = 18 oz across 4 sessions on 2 days -> 9 oz/day, 4.5 oz/session, avg duration = (20+15+25)/3 = 20m
        // Split yield: L = 8.4 oz, R = 5.6 oz -> L = 60%, R = 40%
        let basePumps: [EventDTO] = [
            makeEvent(
                type: .pump,
                startedAt: makeDate(day: 20, hour: 3, minute: 0),
                metadata: .pump(PumpMetadata(amountOz: 6.0, side: .both, durationMinutes: 20, leftAmountOz: 3.6, rightAmountOz: 2.4))
            ),
            makeEvent(
                type: .pump,
                startedAt: makeDate(day: 20, hour: 9, minute: 0),
                metadata: .pump(PumpMetadata(amountOz: 5.0, side: .both, durationMinutes: 15, leftAmountOz: 3.0, rightAmountOz: 2.0))
            ),
            makeEvent(
                type: .pump,
                startedAt: makeDate(day: 21, hour: 8, minute: 30),
                metadata: .pump(PumpMetadata(amountOz: 3.0, side: .both, durationMinutes: 25, leftAmountOz: 1.8, rightAmountOz: 1.2))
            ),
            makeEvent(
                type: .pump,
                startedAt: makeDate(day: 21, hour: 20, minute: 0),
                metadata: .pump(PumpMetadata(amountOz: 4.0, side: .both, durationMinutes: 0))
            )
        ]

        // Case 1: Surplus (BM bottles = 12 oz total -> 6 oz/day; pumped = 9 oz/day -> +3 oz/day surplus)
        let surplusEvents = basePumps + [
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 10),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 6.0))
            ),
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 21, hour: 10),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 6.0))
            )
        ]

        let surplusSummary = RhythmPeriodAnalytics.summarize(
            events: surplusEvents,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )

        #expect(surplusSummary.pumping.sessionCount == 4)
        #expect(abs(surplusSummary.pumping.totalOz - 18.0) < 0.01)
        #expect(abs(surplusSummary.pumping.avgOzPerDay - 9.0) < 0.01)
        #expect(abs(surplusSummary.pumping.avgSessionsPerDay - 2.0) < 0.01)
        #expect(abs((surplusSummary.pumping.avgPerSessionOz ?? 0) - 4.5) < 0.01)
        #expect(abs((surplusSummary.pumping.avgDurationMinutes ?? 0) - 20.0) < 0.01)
        #expect(abs((surplusSummary.pumping.netBreastMilkBalanceOzPerDay ?? 0) - 3.0) < 0.01)
        #expect(abs((surplusSummary.pumping.leftYieldSharePercent ?? 0) - 60.0) < 0.2)
        #expect(abs((surplusSummary.pumping.rightYieldSharePercent ?? 0) - 40.0) < 0.2)

        // All 4 time-of-day slots in chronological order
        let slots = surplusSummary.pumping.timeOfDayBuckets
        #expect(slots.map(\.slot) == [.early, .morning, .afternoon, .evening])
        #expect(slots.map(\.shortRange) == ["12a–6a", "6a–12p", "12p–6p", "6p–12a"])
        #expect(slots[0].sessionCount == 1 && abs(slots[0].avgOz - 6.0) < 0.01)
        #expect(slots[1].sessionCount == 2 && abs(slots[1].avgOz - 4.0) < 0.01)
        #expect(slots[2].sessionCount == 0 && slots[2].avgOz == 0)
        #expect(slots[3].sessionCount == 1 && abs(slots[3].avgOz - 4.0) < 0.01)

        // Case 2: Deficit (BM bottles = 24 oz total -> 12 oz/day; pumped = 9 oz/day -> -3 oz/day deficit)
        let deficitEvents = basePumps + [
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 20, hour: 10),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 12.0))
            ),
            makeEvent(
                type: .feeding,
                startedAt: makeDate(day: 21, hour: 10),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 12.0))
            )
        ]
        let deficitSummary = RhythmPeriodAnalytics.summarize(
            events: deficitEvents,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )
        #expect(abs((deficitSummary.pumping.netBreastMilkBalanceOzPerDay ?? 0) - (-3.0)) < 0.01)

        // Case 3: No BM bottles -> net balance is nil
        let noBMSummary = RhythmPeriodAnalytics.summarize(
            events: basePumps,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )
        #expect(noBMSummary.pumping.netBreastMilkBalanceOzPerDay == nil)
        #expect(noBMSummary.pumping.netBreastMilkBalanceMlPerDay == nil)
    }

    @Test("Diaper & Health metrics: wet/dirty/both, poop cadence, consistency/color, rash, Vitamin D adherence, other meds, baths")
    func diaperAndHealthMetrics() {
        let now = makeDate(day: 28, hour: 12)
        let anchor = makeDate(day: 21, hour: 12)

        // 4 logged days: Nov 18, 19, 20, 21.
        let events: [EventDTO] = [
            // Day 1 (Nov 18): 1 wet-only, 1 both (soft, yellow, rash), Vit D (2 doses -> still 1 day!), Tylenol, Bath
            makeEvent(
                type: .diaper,
                startedAt: makeDate(day: 18, hour: 8),
                metadata: .diaper(DiaperMetadata(peeSize: .medium))
            ),
            makeEvent(
                type: .diaper,
                startedAt: makeDate(day: 18, hour: 14),
                metadata: .diaper(DiaperMetadata(peeSize: .large, poopSize: .medium, rash: true, poopColor: .yellow, poopConsistency: .soft))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 18, hour: 9),
                metadata: .medicine(MedicineMetadata(name: "Vitamin D", category: .supplement, dose: 1, unit: .drops))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 18, hour: 18),
                metadata: .medicine(MedicineMetadata(name: "Vit. D3", category: .supplement, dose: 1, unit: .drops))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 18, hour: 19),
                metadata: .medicine(MedicineMetadata(name: "Tylenol", category: .medicine, dose: 2.5, unit: .ml))
            ),
            makeEvent(
                type: .bath,
                startedAt: makeDate(day: 18, hour: 18, minute: 30),
                metadata: .bath(BathMetadata(washedHair: true))
            ),

            // Day 2 (Nov 19): 1 wet-only, Vit D, Tylenol, Saline Drops, Probiotic, Gas Drops, Zinc Cream
            makeEvent(
                type: .diaper,
                startedAt: makeDate(day: 19, hour: 8),
                metadata: .diaper(DiaperMetadata(peeSize: .large))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 19, hour: 9),
                metadata: .medicine(MedicineMetadata(name: "Vit D", category: .supplement, dose: 1, unit: .drops))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 19, hour: 11),
                metadata: .medicine(MedicineMetadata(name: "Tylenol", category: .medicine, dose: 2.5, unit: .ml))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 19, hour: 12),
                metadata: .medicine(MedicineMetadata(name: "Saline Drops", category: .medicine, dose: 2, unit: .drops))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 19, hour: 13),
                metadata: .medicine(MedicineMetadata(name: "Probiotic", category: .supplement, dose: 5, unit: .drops))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 19, hour: 14),
                metadata: .medicine(MedicineMetadata(name: "Gas Drops", category: .medicine, dose: 0.3, unit: .ml))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 19, hour: 15),
                metadata: .medicine(MedicineMetadata(name: "Zinc Cream", category: .topical))
            ),

            // Day 3 (Nov 20): 1 dirty-only (soft, brown), Vit D, Tylenol, Saline Drops, Bath
            makeEvent(
                type: .diaper,
                startedAt: makeDate(day: 20, hour: 10),
                metadata: .diaper(DiaperMetadata(poopSize: .small, rash: false, poopColor: .brown, poopConsistency: .soft))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 20, hour: 9),
                metadata: .medicine(MedicineMetadata(name: "Vitamin D drops", category: .supplement, dose: 1, unit: .drops))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 20, hour: 11),
                metadata: .medicine(MedicineMetadata(name: "Tylenol", category: .medicine, dose: 2.5, unit: .ml))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 20, hour: 12),
                metadata: .medicine(MedicineMetadata(name: "Saline Drops", category: .medicine, dose: 2, unit: .drops))
            ),
            makeEvent(
                type: .bath,
                startedAt: makeDate(day: 20, hour: 18, minute: 30),
                metadata: .bath(BathMetadata(washedHair: false))
            ),

            // Day 4 (Nov 21): 1 wet-only, Vitamin C (NOT Vitamin D!), Probiotic
            makeEvent(
                type: .diaper,
                startedAt: makeDate(day: 21, hour: 8),
                metadata: .diaper(DiaperMetadata(peeSize: .medium))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 21, hour: 9),
                metadata: .medicine(MedicineMetadata(name: "Vitamin C", category: .supplement))
            ),
            makeEvent(
                type: .medicine,
                startedAt: makeDate(day: 21, hour: 10),
                metadata: .medicine(MedicineMetadata(name: "Probiotic", category: .supplement, dose: 5, unit: .drops))
            )
        ]

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .week,
            anchorDate: anchor,
            now: now,
            timeZone: testTZ
        )

        #expect(summary.loggedDayCount == 4)

        // Diapers: 5 total, 4 wet (incl. 1 both), 2 dirty (incl. 1 both), 1 both, 1 rash
        #expect(summary.diaper.totalCount == 5)
        #expect(summary.diaper.wetCount == 4)
        #expect(summary.diaper.dirtyCount == 2)
        #expect(summary.diaper.bothCount == 1)
        #expect(summary.diaper.rashCount == 1)
        #expect(abs(summary.diaper.avgTotalPerDay - 1.25) < 0.01)
        #expect(abs(summary.diaper.avgWetPerDay - 1.0) < 0.01)
        #expect(abs(summary.diaper.avgDirtyPerDay - 0.5) < 0.01)
        #expect(abs((summary.diaper.avgDaysPerPoop ?? 0) - 2.0) < 0.01) // 4 logged days / 2 dirty = 2.0
        #expect(summary.diaper.mostCommonPoopConsistency == .soft)
        // Yellow (1) vs Brown (1) -> canonical CaseIterable order has .yellow before .brown -> deterministic!
        #expect(summary.diaper.mostCommonPoopColor == .yellow)

        // Health: Vit D logged on 3 of 4 days = 75% (3 + 6 + 3 + 2 = 14 medicine events total)
        #expect(summary.health.vitaminDDaysLogged == 3)
        #expect(abs(summary.health.vitaminDAdherencePercent - 75.0) < 0.01)
        #expect(summary.health.totalMedicineCount == 14)
        // Top 4 non-Vit-D meds: Tylenol(3), Probiotic(2), Saline Drops(2), Gas Drops(1) (alphabetical tie-break among 1-dose meds)
        #expect(summary.health.otherMedications.count == 4)
        #expect(summary.health.otherMedications[0].name == "Tylenol")
        #expect(summary.health.otherMedications[0].totalDoses == 3)
        #expect(summary.health.otherMedications[0].daysLogged == 3)
        #expect(summary.health.otherMedications[1].name == "Probiotic")
        #expect(summary.health.otherMedications[2].name == "Saline Drops")
        #expect(summary.health.otherMedications[3].name == "Gas Drops")
        // Baths: 2 baths across 4 logged days -> (2 / 4) * 7 = 3.5 baths/week
        #expect(summary.health.bathCount == 2)
        #expect(abs(summary.health.avgBathsPerWeek - 3.5) < 0.01)
    }

    @Test("Month sparse axis ticks, Year 12-month daily averages without partial-month cliff drop, and period-over-period deltas")
    func monthYearBucketsAndPeriodDeltas() {
        // Now = Nov 5, 2026 at 9:00 AM
        let now = makeDate(year: 2026, month: 11, day: 5, hour: 9, minute: 0)

        var events: [EventDTO] = []

        // Prior year (2025): Oct 10 & Oct 11 -> 16 oz/day, 12h sleep/day (720m), 2 wet/day
        for day in [10, 11] {
            events.append(makeEvent(
                type: .feeding,
                startedAt: makeDate(year: 2025, month: 10, day: day, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 16))
            ))
            events.append(makeEvent(
                type: .sleep,
                startedAt: makeDate(year: 2025, month: 10, day: day, hour: 10),
                endedAt: makeDate(year: 2025, month: 10, day: day, hour: 22),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ))
            events.append(makeEvent(
                type: .diaper,
                startedAt: makeDate(year: 2025, month: 10, day: day, hour: 12),
                metadata: .diaper(DiaperMetadata(peeSize: .medium))
            ))
            events.append(makeEvent(
                type: .diaper,
                startedAt: makeDate(year: 2025, month: 10, day: day, hour: 16),
                metadata: .diaper(DiaperMetadata(peeSize: .medium))
            ))
        }

        // Oct 2026 (prior month): 10 logged days -> 20 oz/day, 13h sleep (780m: 600m night + 180m nap), 4 wet/day
        for day in 1 ... 10 {
            events.append(makeEvent(
                type: .feeding,
                startedAt: makeDate(year: 2026, month: 10, day: day, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 20))
            ))
            events.append(makeEvent(
                type: .sleep,
                startedAt: makeDate(year: 2026, month: 10, day: day, hour: 0),
                endedAt: makeDate(year: 2026, month: 10, day: day, hour: 10),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ))
            events.append(makeEvent(
                type: .sleep,
                startedAt: makeDate(year: 2026, month: 10, day: day, hour: 13),
                endedAt: makeDate(year: 2026, month: 10, day: day, hour: 16),
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            ))
            for h in [8, 11, 14, 18] {
                events.append(makeEvent(
                    type: .diaper,
                    startedAt: makeDate(year: 2026, month: 10, day: day, hour: h),
                    metadata: .diaper(DiaperMetadata(peeSize: .medium))
                ))
            }
        }

        // Nov 2026 (current partial month): Nov 1..4 completed -> 24 oz/day, 14h sleep (840m: 660m night + 180m nap), 5 wet/day
        // Note: Use exact elapsed TimeInterval on Nov 1 because Nov 1, 2026 is US DST fall-back (25-hour day in America/Los_Angeles).
        for day in 1 ... 4 {
            events.append(makeEvent(
                type: .feeding,
                startedAt: makeDate(year: 2026, month: 11, day: day, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 24))
            ))
            let nightStart = makeDate(year: 2026, month: 11, day: day, hour: 0)
            events.append(makeEvent(
                type: .sleep,
                startedAt: nightStart,
                endedAt: nightStart.addingTimeInterval(11 * 3600),
                metadata: .sleep(SleepMetadata(sleepType: .night))
            ))
            let napStart = makeDate(year: 2026, month: 11, day: day, hour: 13)
            events.append(makeEvent(
                type: .sleep,
                startedAt: napStart,
                endedAt: napStart.addingTimeInterval(3 * 3600),
                metadata: .sleep(SleepMetadata(sleepType: .nap))
            ))
            for h in [7, 10, 13, 16, 19] {
                events.append(makeEvent(
                    type: .diaper,
                    startedAt: makeDate(year: 2026, month: 11, day: day, hour: h),
                    metadata: .diaper(DiaperMetadata(peeSize: .medium))
                ))
            }
        }
        // Nov 5 (Today, incomplete): only 4 oz so far
        events.append(makeEvent(
            type: .feeding,
            startedAt: makeDate(year: 2026, month: 11, day: 5, hour: 8),
            metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 4))
        ))

        // 1. Month summary (November 2026 vs October 2026)
        let monthSummary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .month,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )

        #expect(monthSummary.rangeTitle == "November 2026")
        #expect(monthSummary.totalCalendarDays == 30)
        #expect(monthSummary.loggedDayCount == 4)
        #expect(monthSummary.excludedIncompleteToday == true)
        #expect(monthSummary.hasPreviousPeriodData == true)
        #expect(monthSummary.trendBuckets.count == 30)

        // Sparse x-axis labels only on days 1, 8, 15, 22, 29
        let labeledDays = monthSummary.trendBuckets.compactMap(\.axisLabel)
        #expect(labeledDays == ["1", "8", "15", "22", "29"])
        // Today (Nov 5 = index 4) still populated on chart with 4 oz and isIncompleteToday = true
        #expect(monthSummary.trendBuckets[4].isIncompleteToday == true)
        #expect(abs(monthSummary.trendBuckets[4].bottleOz - 4.0) < 0.01)

        // Deltas vs October 2026:
        // Sleep: 840 - 780 = +60m, Night: 660 - 600 = +60m, Longest stretch: 660 - 600 = +60m
        #expect(abs((monthSummary.sleep.deltaTotalMinutesPerDay ?? 0) - 60.0) < 0.01)
        #expect(abs((monthSummary.sleep.deltaNightMinutesPerDay ?? 0) - 60.0) < 0.01)
        #expect(abs((monthSummary.sleep.deltaLongestStretchMinutes ?? 0) - 60.0) < 0.01)
        // Bottle: 24 - 20 = +4 oz/day, Wet diapers: 5 - 4 = +1/day
        #expect(abs((monthSummary.feeding.deltaBottleOzPerDay ?? 0) - 4.0) < 0.01)
        #expect(abs((monthSummary.diaper.deltaWetPerDay ?? 0) - 1.0) < 0.01)

        // 2. Year summary (2026 vs 2025)
        let yearSummary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .year,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )

        #expect(yearSummary.rangeTitle == "2026")
        #expect(yearSummary.totalCalendarDays == 365)
        #expect(yearSummary.loggedDayCount == 14) // 10 in Oct + 4 completed in Nov
        #expect(yearSummary.excludedIncompleteToday == true)
        #expect(yearSummary.hasPreviousPeriodData == true)
        #expect(yearSummary.trendBuckets.count == 12)
        #expect(yearSummary.trendBuckets.compactMap(\.axisLabel) == ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"])

        // October bucket (index 9): 10 logged days, daily avg 20 oz, 780m sleep
        let octBucket = yearSummary.trendBuckets[9]
        #expect(octBucket.detailTitle == "October 2026")
        #expect(octBucket.loggedDayCount == 10)
        #expect(octBucket.isIncompleteToday == false)
        #expect(abs(octBucket.bottleOz - 20.0) < 0.01)
        #expect(abs(octBucket.totalSleepMinutes - 780.0) < 0.01)

        // November bucket (index 10): 4 completed logged days (excl. incomplete Nov 5), daily avg 24 oz, 840m sleep -> NO cliff drop!
        let novBucket = yearSummary.trendBuckets[10]
        #expect(novBucket.detailTitle == "November 2026")
        #expect(novBucket.loggedDayCount == 4)
        #expect(novBucket.isIncompleteToday == false)
        #expect(abs(novBucket.bottleOz - 24.0) < 0.01)
        #expect(abs(novBucket.totalSleepMinutes - 840.0) < 0.01)

        // Prior year 2025 had no prior year (2024) -> stepping back to 2025 has nil deltas
        let year2025 = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .year,
            anchorDate: makeDate(year: 2025, month: 6, day: 1),
            now: now,
            timeZone: testTZ
        )
        #expect(year2025.hasPreviousPeriodData == false)
        #expect(year2025.sleep.deltaTotalMinutesPerDay == nil)
        #expect(year2025.feeding.deltaBottleOzPerDay == nil)
        #expect(year2025.diaper.deltaWetPerDay == nil)

        // Year current-month fallback when Today is the 1st of the month and only day logged in that month
        let nov1Morning = makeDate(year: 2026, month: 11, day: 1, hour: 10, minute: 0)
        let firstOfMonthEvents: [EventDTO] = [
            makeEvent(
                type: .feeding,
                startedAt: makeDate(year: 2026, month: 10, day: 15, hour: 9),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 20))
            ),
            makeEvent(
                type: .feeding,
                startedAt: makeDate(year: 2026, month: 11, day: 1, hour: 8),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 5))
            )
        ]
        let firstOfMonthYear = RhythmPeriodAnalytics.summarize(
            events: firstOfMonthEvents,
            period: .year,
            anchorDate: nov1Morning,
            now: nov1Morning,
            timeZone: testTZ
        )
        #expect(firstOfMonthYear.loggedDayCount == 1)
        #expect(firstOfMonthYear.excludedIncompleteToday == true)
        #expect(abs(firstOfMonthYear.feeding.avgBottleOzPerDay - 20.0) < 0.01)
        #expect(firstOfMonthYear.trendBuckets[10].loggedDayCount == 1)
        #expect(firstOfMonthYear.trendBuckets[10].isIncompleteToday == true)
        #expect(abs(firstOfMonthYear.trendBuckets[10].bottleOz - 5.0) < 0.01)

        // DST fall-back day (Nov 1, 2026 in America/Los_Angeles): 00:00 PDT -> 11:00 PST is 12 real elapsed hours (720m)
        let dstFallBackEvent = makeEvent(
            type: .sleep,
            startedAt: makeDate(year: 2026, month: 11, day: 1, hour: 0),
            endedAt: makeDate(year: 2026, month: 11, day: 1, hour: 11),
            metadata: .sleep(SleepMetadata(sleepType: .night))
        )
        let dstSummary = RhythmPeriodAnalytics.summarize(
            events: [dstFallBackEvent],
            period: .week,
            anchorDate: makeDate(year: 2026, month: 11, day: 3, hour: 12),
            now: makeDate(year: 2026, month: 11, day: 3, hour: 12),
            timeZone: testTZ
        )
        #expect(abs(dstSummary.sleep.avgNightMinutesPerDay - 720.0) < 0.01)
    }

    @Test("Pediatrician Visit Snapshot text is calm, complete, unit-aware, with zero exclamation marks and zero emoji")
    func pediatricianSnapshotFormatting() {
        let now = makeDate(day: 25, hour: 12, minute: 54)
        let seed = SampleSeedData.makeDemoState(referenceDate: now, timeZone: testTZ)
        // Add pumping, Vitamin D, Tylenol, and a meal with foods on completed prior days so every snapshot line renders.
        var events = seed.events
        events.append(makeEvent(
            type: .pump,
            startedAt: makeDate(day: 23, hour: 9),
            metadata: .pump(PumpMetadata(amountOz: 12.0, side: .both, durationMinutes: 20))
        ))
        events.append(makeEvent(
            type: .pump,
            startedAt: makeDate(day: 24, hour: 9),
            metadata: .pump(PumpMetadata(amountOz: 12.0, side: .both, durationMinutes: 20))
        ))
        events.append(makeEvent(
            type: .medicine,
            startedAt: makeDate(day: 23, hour: 8),
            metadata: .medicine(MedicineMetadata(name: "Vitamin D", category: .supplement, dose: 1, unit: .drops))
        ))
        events.append(makeEvent(
            type: .medicine,
            startedAt: makeDate(day: 24, hour: 8),
            metadata: .medicine(MedicineMetadata(name: "Vitamin D", category: .supplement, dose: 1, unit: .drops))
        ))
        events.append(makeEvent(
            type: .medicine,
            startedAt: makeDate(day: 24, hour: 19),
            metadata: .medicine(MedicineMetadata(name: "Tylenol", category: .medicine, dose: 2.5, unit: .ml))
        ))
        events.append(makeEvent(
            type: .meal,
            startedAt: makeDate(day: 24, hour: 8, minute: 15),
            notes: "Oatmeal, banana",
            metadata: .meal(MealMetadata(mealSlot: .breakfast, portionEaten: .most))
        ))

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .week,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )

        let ozText = summary.pediatricianSnapshotText(babyName: "Blythe", ageLabel: "8 months", unit: .oz)
        #expect(ozText.contains("Blythe (8 months) · Nov 19 – 25 (6 completed days, excl. today)"))
        #expect(ozText.contains("Sleep:"))
        #expect(ozText.contains("Milk & Feeding:"))
        #expect(ozText.contains("oz/day"))
        #expect(ozText.contains("Pumping:"))
        #expect(ozText.contains("surplus"))
        #expect(ozText.contains("Solids:"))
        #expect(ozText.contains("Diapers:"))
        #expect(ozText.contains("Supplements & Meds:"))
        #expect(ozText.contains("Vitamin D 2 of 6 days (33%)"))
        #expect(ozText.contains("Tylenol (1 dose)"))
        #expect(!ozText.contains("!"))
        #expect(!containsEmoji(ozText))

        let mlText = summary.pediatricianSnapshotText(babyName: "Blythe", ageLabel: "8 months", unit: .ml)
        #expect(mlText.contains("mL/day"))
        #expect(!mlText.contains("!"))
        #expect(!containsEmoji(mlText))
    }

    @Test("BlythesLifeStore caches rhythmPeriodSummary, invalidates on add/edit/delete, and steps Week/Month/Year cleanly")
    @MainActor
    func storeCacheInvalidationAndPeriodStepping() throws {
        let now = makeDate(year: 2026, month: 11, day: 25, hour: 12, minute: 54)
        let store = BlythesLifeStore.makeDemo(referenceDate: now)

        // Initial summary (6 completed days Nov 19..24, excl. today Nov 25)
        let initial = store.rhythmPeriodSummary(period: .week)
        #expect(initial.loggedDayCount == 6)
        #expect(initial.excludedIncompleteToday == true)
        let initialBottles = initial.feeding.bottleCount

        // Second call hits cache identically
        let cached = store.rhythmPeriodSummary(period: .week)
        #expect(cached == initial)

        // Adding an event on a completed day (Nov 24) invalidates cache immediately
        let created = store.logBottle(
            startedAt: makeDate(year: 2026, month: 11, day: 24, hour: 15, minute: 0),
            amount: 5.0,
            unit: .oz,
            substance: .breastMilk
        )
        let added = try #require(created.first)
        let afterAdd = store.rhythmPeriodSummary(period: .week)
        #expect(afterAdd.feeding.bottleCount == initialBottles + 1)
        #expect(afterAdd.feeding.avgBottleOzPerDay > initial.feeding.avgBottleOzPerDay)

        // Editing that event invalidates cache immediately
        var edited = added
        edited.metadata = .feeding(FeedingMetadata(method: .bottle, substance: .breastMilk, amountOz: 8.0))
        store.updateEvent(edited)
        let afterEdit = store.rhythmPeriodSummary(period: .week)
        #expect(afterEdit.feeding.avgBottleOzPerDay > afterAdd.feeding.avgBottleOzPerDay)

        // Deleting that event invalidates cache immediately
        store.deleteEvent(edited)
        let afterDelete = store.rhythmPeriodSummary(period: .week)
        #expect(afterDelete.feeding.bottleCount == initialBottles)
        #expect(abs(afterDelete.feeding.avgBottleOzPerDay - initial.feeding.avgBottleOzPerDay) < 0.001)

        // Direct mutation on `store.events` invalidates cache via `didSet`
        store.events.append(
            makeEvent(
                type: .feeding,
                startedAt: makeDate(year: 2026, month: 11, day: 24, hour: 16, minute: 0),
                metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 6.0))
            )
        )
        let afterAppend = store.rhythmPeriodSummary(period: .week)
        #expect(afterAppend.feeding.bottleCount == initialBottles + 1)

        // Midnight rollover via `tick(now:)` recomputes with the new today boundary
        store.tick(now: makeDate(year: 2026, month: 11, day: 26, hour: 8, minute: 0))
        let afterMidnight = store.rhythmPeriodSummary(period: .week)
        #expect(afterMidnight.rangeTitle == "Nov 20 – 26")
        #expect(afterMidnight.loggedDayCount == 6) // Nov 20..25 now completed, Nov 26 excluded
        // Restore reference `now` for stepping checks below
        store.tick(now: now)

        // Stepping anchors across Week / Month / Year
        let cal = store.profileCalendar
        let prevWeek = try #require(store.rhythmPeriodAnchorForStepping(.week, from: nil, by: -1))
        #expect(cal.isDate(prevWeek, inSameDayAs: makeDate(year: 2026, month: 11, day: 18)))
        #expect(store.rhythmPeriodAnchorForStepping(.week, from: prevWeek, by: 1) == nil)
        #expect(store.rhythmPeriodAnchorForStepping(.week, from: nil, by: 1) == nil)

        let octAnchor = try #require(store.rhythmPeriodAnchorForStepping(.month, from: nil, by: -1))
        #expect(cal.component(.year, from: octAnchor) == 2026)
        #expect(cal.component(.month, from: octAnchor) == 10)
        #expect(cal.component(.day, from: octAnchor) == 1)
        let sepAnchor = try #require(store.rhythmPeriodAnchorForStepping(.month, from: octAnchor, by: -1))
        #expect(cal.component(.month, from: sepAnchor) == 9)
        #expect(store.rhythmPeriodAnchorForStepping(.month, from: octAnchor, by: 1) == nil)

        let prevYear = try #require(store.rhythmPeriodAnchorForStepping(.year, from: nil, by: -1))
        #expect(cal.component(.year, from: prevYear) == 2025)
        #expect(cal.component(.month, from: prevYear) == 1)
        #expect(store.rhythmPeriodAnchorForStepping(.year, from: prevYear, by: 1) == nil)
    }

    @Test("Performance & accuracy across 10,000 events spanning two full years")
    func tenThousandEventsPerformance() {
        let now = makeDate(year: 2026, month: 11, day: 25, hour: 12)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = testTZ
        let start = makeDate(year: 2025, month: 1, day: 1, hour: 8)

        var events: [EventDTO] = []
        events.reserveCapacity(10_000)
        for i in 0 ..< 10_000 {
            let dayOffset = i % 680
            let eventDay = calendar.date(byAdding: .day, value: dayOffset, to: start)!
            let hour = 7 + (i % 12)
            let ts = eventDay.addingTimeInterval(TimeInterval((hour - 8) * 3600))
            if i % 3 == 0 {
                events.append(makeEvent(
                    type: .feeding,
                    startedAt: ts,
                    metadata: .feeding(FeedingMetadata(method: .bottle, substance: .formula, amountOz: 4.0))
                ))
            } else if i % 3 == 1 {
                events.append(makeEvent(
                    type: .diaper,
                    startedAt: ts,
                    metadata: .diaper(DiaperMetadata(peeSize: .medium))
                ))
            } else {
                events.append(makeEvent(
                    type: .sleep,
                    startedAt: ts,
                    endedAt: ts.addingTimeInterval(3600),
                    metadata: .sleep(SleepMetadata(sleepType: .nap))
                ))
            }
        }

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: .year,
            anchorDate: now,
            now: now,
            timeZone: testTZ
        )

        #expect(summary.loggedDayCount > 300)
        #expect(summary.hasPreviousPeriodData == true)
        #expect(summary.trendBuckets.count == 12)
    }
}
