import BlythesLifeShared
import CryptoKit
import Foundation

/// Idempotent importer for Huckleberry 8–9 column CSV exports.
/// Generates deterministic `externalId = "hb:<16-hex>"` keys using SHA-256 so overlapping re-imports never duplicate.
public enum HuckleberryCSVImporter: Sendable {
    public struct ParseSummary: Sendable, Equatable {
        public var events: [EventDTO]
        public var skippedRowCount: Int
        public var duplicateRowCount: Int
        public var unrecognizedRowCount: Int

        public init(
            events: [EventDTO],
            skippedRowCount: Int,
            duplicateRowCount: Int = 0,
            unrecognizedRowCount: Int = 0
        ) {
            self.events = events
            self.skippedRowCount = skippedRowCount
            self.duplicateRowCount = duplicateRowCount
            self.unrecognizedRowCount = unrecognizedRowCount
        }
    }

    /// Parses a Huckleberry CSV export string into canonical `EventDTO`s with deterministic `hb:<16-hex>` external IDs.
    public static func parse(
        csvString: String,
        profileId: UUID,
        userId: UUID,
        timezone: String = TimeZone.current.identifier
    ) -> [EventDTO] {
        parseDetailed(
            csvString: csvString,
            profileId: profileId,
            userId: userId,
            timezone: timezone
        ).events
    }

    public static func parseDetailed(
        csvString: String,
        profileId: UUID,
        userId: UUID,
        timezone: String = TimeZone.current.identifier
    ) -> ParseSummary {
        let cleaned = stripUTF8BOM(csvString)
        let rows = parseCSVRows(cleaned)
        guard let headerRow = rows.first else {
            return ParseSummary(events: [], skippedRowCount: 0)
        }

        let columns = ColumnMap(header: headerRow)
        let tz = TimeZone(identifier: timezone) ?? .current
        var timestampParser = TimestampParser(timeZone: tz)
        let now = Date()

        var events: [EventDTO] = []
        var duplicates = 0
        var unrecognized = 0
        var seenExternalIds: Set<String> = []

        for row in rows.dropFirst() {
            if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                continue
            }

            let rawType = columns.value(in: row, key: .type)
            let rawStart = columns.value(in: row, key: .start)
            let rawEnd = columns.value(in: row, key: .end)
            let rawDuration = columns.value(in: row, key: .duration)
            let rawStartCondition = columns.value(in: row, key: .startCondition)
            let rawStartLocation = columns.value(in: row, key: .startLocation)
            let rawEndCondition = columns.value(in: row, key: .endCondition)
            let rawEndLocation = columns.value(in: row, key: .endLocation)
            let rawNotes = columns.value(in: row, key: .notes)

            guard !rawType.isEmpty, let startedAt = timestampParser.parse(rawStart) else {
                unrecognized += 1
                continue
            }

            let parsedEnd = timestampParser.parse(rawEnd)
            let durationMinutes = parseDurationMinutes(rawDuration)
            let effectiveEnd: Date? = {
                if let parsedEnd, parsedEnd >= startedAt {
                    return parsedEnd
                }
                if let durationMinutes, durationMinutes > 0 {
                    return startedAt.addingTimeInterval(durationMinutes * 60)
                }
                return nil
            }()

            let externalId = makeExternalId(
                profileId: profileId,
                rawType: rawType,
                startedAt: startedAt,
                endedAt: effectiveEnd,
                startCondition: rawStartCondition,
                startLocation: rawStartLocation,
                endCondition: rawEndCondition,
                endLocation: rawEndLocation,
                notes: rawNotes
            )

            guard seenExternalIds.insert(externalId).inserted else {
                duplicates += 1
                continue
            }

            let trimmedNotes = nonEmpty(rawNotes)
            guard let built = buildEventMetadata(
                rawType: rawType,
                startedAt: startedAt,
                endedAt: effectiveEnd,
                rawDuration: rawDuration,
                durationMinutes: durationMinutes,
                startCondition: rawStartCondition,
                startLocation: rawStartLocation,
                endCondition: rawEndCondition,
                endLocation: rawEndLocation,
                notes: trimmedNotes,
                timeZone: tz
            ) else {
                unrecognized += 1
                continue
            }

            let event = EventDTO(
                id: UUID(),
                profileId: profileId,
                eventType: built.type,
                startedAt: startedAt,
                endedAt: built.endedAt,
                timezone: timezone,
                notes: built.notes,
                metadata: built.metadata,
                source: .importHuckleberry,
                scanId: nil,
                externalId: externalId,
                createdBy: userId,
                updatedBy: userId,
                createdAt: now,
                updatedAt: now,
                deletedAt: nil
            )
            events.append(event)
        }

        return ParseSummary(
            events: events,
            skippedRowCount: duplicates + unrecognized,
            duplicateRowCount: duplicates,
            unrecognizedRowCount: unrecognized
        )
    }

    // MARK: - Deterministic External ID

    public static func makeExternalId(
        profileId: UUID,
        rawType: String,
        startedAt: Date,
        endedAt: Date?,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        endLocation: String,
        notes: String
    ) -> String {
        let isoStart = BlythesLifeJSONCoding.formatISO8601(startedAt)
        let isoEnd = endedAt.map(BlythesLifeJSONCoding.formatISO8601) ?? ""
        let canonical = [
            profileId.uuidString.lowercased(),
            rawType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            isoStart,
            isoEnd,
            startCondition.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            startLocation.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            endCondition.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            endLocation.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            notes.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        ].joined(separator: "|")

        let digest = SHA256.hash(data: Data(canonical.utf8))
        let hex = digest.prefix(8).map { String(format: "%02x", $0) }.joined()
        return "hb:\(hex)"
    }

    // MARK: - Row Type Mapping

    private struct BuiltEvent {
        var type: EventType
        var metadata: EventMetadata
        var endedAt: Date?
        var notes: String?
    }

    private static func buildEventMetadata(
        rawType: String,
        startedAt: Date,
        endedAt: Date?,
        rawDuration: String,
        durationMinutes: Double?,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        endLocation: String,
        notes: String?,
        timeZone: TimeZone
    ) -> BuiltEvent? {
        let normalizedType = rawType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        switch normalizedType {
        case "sleep":
            return buildSleep(
                startedAt: startedAt,
                endedAt: endedAt,
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                notes: notes,
                timeZone: timeZone
            )

        case "feed", "feeding", "bottle", "nursing", "breast":
            return buildFeed(
                rawType: normalizedType,
                startedAt: startedAt,
                endedAt: endedAt,
                durationMinutes: durationMinutes,
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                endLocation: endLocation,
                notes: notes
            )

        case "pump", "pumping":
            return buildPump(
                endedAt: endedAt,
                durationMinutes: durationMinutes,
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                endLocation: endLocation,
                notes: notes
            )

        case "diaper":
            return buildDiaper(
                rawDuration: rawDuration,
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                notes: notes
            )

        case "solids", "solid", "meal", "food":
            return buildMeal(
                startedAt: startedAt,
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                notes: notes,
                timeZone: timeZone
            )

        case "meds", "med", "medicine", "medication", "supplement", "care":
            return buildMedicine(
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                notes: notes
            )

        case "bath":
            let combined = [startCondition, startLocation, endCondition, notes ?? ""].joined(separator: " ").lowercased()
            let washedHair = combined.contains("shampoo") || combined.contains("hair")
            return BuiltEvent(
                type: .bath,
                metadata: .bath(BathMetadata(washedHair: washedHair)),
                endedAt: endedAt,
                notes: notes
            )

        case "growth":
            return buildGrowth(
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                notes: notes
            )

        case "temp", "temperature":
            return buildTemperature(
                startCondition: startCondition,
                startLocation: startLocation,
                endCondition: endCondition,
                notes: notes
            )

        case "tummy time", "tummytime", "tummy":
            return buildTummyTime(
                startedAt: startedAt,
                endedAt: endedAt,
                durationMinutes: durationMinutes,
                notes: notes
            )

        case "note", "notes", "activity":
            let fallbackText = [startCondition, endCondition, notes ?? ""]
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: " · ")
            return BuiltEvent(
                type: .note,
                metadata: .note(NoteMetadata()),
                endedAt: nil,
                notes: nonEmpty(fallbackText)
            )

        default:
            return nil
        }
    }

    private static func buildSleep(
        startedAt: Date,
        endedAt: Date?,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        notes: String?,
        timeZone: TimeZone
    ) -> BuiltEvent {
        let combined = [startCondition, startLocation, notes ?? ""].joined(separator: " ").lowercased()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let startHour = calendar.component(.hour, from: startedAt)
        let durationMin = endedAt.map { $0.timeIntervalSince(startedAt) / 60.0 } ?? 0

        let sleepType: SleepType
        if combined.contains("night") || combined.contains("bedtime") {
            sleepType = .night
        } else if combined.contains("nap") {
            sleepType = .nap
        } else if durationMin >= 240 || startHour >= 19 || startHour < 6 {
            sleepType = .night
        } else {
            sleepType = .nap
        }

        let location: SleepLocation?
        if combined.contains("crib") || combined.contains("bassinet") {
            location = .crib
        } else if combined.contains("stroller") || combined.contains("car") {
            location = .stroller
        } else if combined.contains("contact") || combined.contains("held") || combined.contains("carrier") {
            location = .contact
        } else {
            location = nil
        }

        let mergedNotes: String? = {
            guard let endCond = nonEmpty(endCondition) else { return notes }
            guard let existing = notes else { return endCond }
            if existing.localizedCaseInsensitiveContains(endCond) {
                return existing
            }
            return "\(existing) · \(endCond)"
        }()

        return BuiltEvent(
            type: .sleep,
            metadata: .sleep(SleepMetadata(sleepType: sleepType, location: location)),
            endedAt: endedAt,
            notes: mergedNotes
        )
    }

    private static func buildFeed(
        rawType: String,
        startedAt: Date,
        endedAt: Date?,
        durationMinutes: Double?,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        endLocation: String,
        notes: String?
    ) -> BuiltEvent {
        let fields = [startCondition, startLocation, endCondition, endLocation]
        let combined = fields.joined(separator: " ").lowercased()

        // Detect bottle volume across condition/location columns (Huckleberry varies by export version).
        let volume = fields.compactMap { parseVolumeFromField($0) }.first
        let rawLeftSeconds = parseSideDurationSeconds(fields: fields, sideToken: "l")
        let rawRightSeconds = parseSideDurationSeconds(fields: fields, sideToken: "r")

        let looksLikeBottle = rawType == "bottle"
            || combined.contains("bottle")
            || combined.contains("formula")
            || combined.contains("mixed")
            || volume != nil

        let looksLikeNursing = rawType == "nursing"
            || rawType == "breast"
            || (!looksLikeBottle && (
                combined.contains("left")
                    || combined.contains("right")
                    || combined.contains("breast")
                    || combined.contains("nurse")
                    || combined.contains("nursing")
                    || rawLeftSeconds != nil
                    || rawRightSeconds != nil
                    || durationMinutes != nil
            ))

        if looksLikeNursing {
            let leftSeconds = rawLeftSeconds.flatMap { $0 > 0 ? $0 : nil }
            let rightSeconds = rawRightSeconds.flatMap { $0 > 0 ? $0 : nil }

            let side: BreastSide
            if (leftSeconds ?? 0) > 0 && (rightSeconds ?? 0) > 0 {
                side = .both
            } else if combined.contains("both") || (combined.contains("left") && combined.contains("right")) {
                side = .both
            } else if combined.contains("left") || (leftSeconds ?? 0) > 0 {
                side = .left
            } else if combined.contains("right") || (rightSeconds ?? 0) > 0 {
                side = .right
            } else {
                side = .both
            }

            let totalMinutes: Double? = {
                if let durationMinutes, durationMinutes > 0 {
                    return durationMinutes
                }
                let sideTotalSeconds = (leftSeconds ?? 0) + (rightSeconds ?? 0)
                if sideTotalSeconds > 0 {
                    return Double(sideTotalSeconds) / 60.0
                }
                if let endedAt, endedAt > startedAt {
                    return endedAt.timeIntervalSince(startedAt) / 60.0
                }
                return nil
            }()

            return BuiltEvent(
                type: .feeding,
                metadata: .feeding(
                    FeedingMetadata(
                        method: .breast,
                        substance: .breastMilk,
                        amountMl: nil,
                        displayUnit: .oz,
                        side: side,
                        durationMinutes: totalMinutes,
                        leftDurationSeconds: leftSeconds,
                        rightDurationSeconds: rightSeconds
                    )
                ),
                endedAt: endedAt,
                notes: notes
            )
        }

        // Bottle feeding
        let substance: FeedingSubstance
        if combined.contains("mixed") || (combined.contains("formula") && combined.contains("breast")) {
            substance = .mixed
        } else if combined.contains("formula") {
            substance = .formula
        } else {
            substance = .breastMilk
        }

        let displayUnit = volume?.unit ?? .oz
        let amountMl: Double? = volume.map { parsed in
            parsed.unit == .ml ? parsed.value : UnitConversion.ozToMl(parsed.value)
        }

        return BuiltEvent(
            type: .feeding,
            metadata: .feeding(
                FeedingMetadata(
                    method: .bottle,
                    substance: substance,
                    amountMl: amountMl,
                    displayUnit: displayUnit
                )
            ),
            endedAt: endedAt,
            notes: notes
        )
    }

    private static func buildPump(
        endedAt: Date?,
        durationMinutes: Double?,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        endLocation: String,
        notes: String?
    ) -> BuiltEvent {
        let toMl: ((value: Double, unit: VolumeUnit)) -> Double = { parsed in
            parsed.unit == .ml ? parsed.value : UnitConversion.ozToMl(parsed.value)
        }

        let startCondVol = parseVolumeFromField(startCondition)
        let endCondVol = parseVolumeFromField(endCondition)

        if let startCondVol, let endCondVol {
            let leftMl = toMl(startCondVol)
            let rightMl = toMl(endCondVol)
            let displayUnit = startCondVol.unit
            let totalMl: Double
            if startCondVol.unit == .oz && endCondVol.unit == .oz {
                totalMl = UnitConversion.ozToMl(startCondVol.value + endCondVol.value)
            } else {
                totalMl = ((leftMl + rightMl) * 10.0).rounded() / 10.0
            }

            let side: BreastSide
            let leftAmountMl: Double?
            let rightAmountMl: Double?
            if leftMl > 0 && rightMl > 0 {
                side = .both
                leftAmountMl = leftMl
                rightAmountMl = rightMl
            } else if leftMl > 0 && rightMl == 0 {
                side = .left
                leftAmountMl = leftMl
                rightAmountMl = nil
            } else if rightMl > 0 && leftMl == 0 {
                side = .right
                leftAmountMl = nil
                rightAmountMl = rightMl
            } else {
                side = .both
                leftAmountMl = 0
                rightAmountMl = 0
            }

            return BuiltEvent(
                type: .pump,
                metadata: .pump(
                    PumpMetadata(
                        amountMl: totalMl,
                        displayUnit: displayUnit,
                        side: side,
                        durationMinutes: durationMinutes,
                        leftAmountMl: leftAmountMl,
                        rightAmountMl: rightAmountMl
                    )
                ),
                endedAt: endedAt,
                notes: notes
            )
        }

        let fields = [startCondition, startLocation, endCondition, endLocation]
        let combined = fields.joined(separator: " ").lowercased()

        // Sum left+right pump volumes if multiple volume columns exist (e.g. Start Location = "2 oz", End Condition = "2.5 oz").
        let parsedVolumes = fields.compactMap { parseVolumeFromField($0) }
        let displayUnit = parsedVolumes.first?.unit ?? .oz
        let totalMl: Double?
        if parsedVolumes.isEmpty {
            totalMl = nil
        } else {
            let sumMl = parsedVolumes.reduce(0.0) { acc, item in
                acc + toMl(item)
            }
            totalMl = (sumMl * 10.0).rounded() / 10.0
        }

        let side: BreastSide
        if combined.contains("both") || parsedVolumes.count >= 2 || (combined.contains("left") && combined.contains("right")) {
            side = .both
        } else if combined.contains("left") {
            side = .left
        } else if combined.contains("right") {
            side = .right
        } else {
            side = .both
        }

        return BuiltEvent(
            type: .pump,
            metadata: .pump(
                PumpMetadata(
                    amountMl: totalMl,
                    displayUnit: displayUnit,
                    side: side,
                    durationMinutes: durationMinutes
                )
            ),
            endedAt: endedAt,
            notes: notes
        )
    }

    private static func buildDiaper(
        rawDuration: String,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        notes: String?
    ) -> BuiltEvent {
        let poopColor = parsePoopColor(in: [rawDuration, startCondition, startLocation, endCondition])
        let poopConsistency = parsePoopConsistency(in: [startCondition, startLocation, endCondition])

        let structuredText = [endCondition, startLocation, startCondition].joined(separator: " ")
        let combined = [startCondition, startLocation, endCondition, notes ?? ""].joined(separator: " ").lowercased()
        let hasBoth = combined.contains("both") || combined.contains("mixed")
        let hasPee = hasBoth || combined.contains("pee") || combined.contains("wet")
        let hasPoop = hasBoth
            || combined.contains("poo")
            || combined.contains("poop")
            || combined.contains("dirty")
            || poopColor != nil
            || poopConsistency != nil
        let rash = combined.contains("rash")

        let detectedSize = parseDiaperSize(in: structuredText)
        let explicitPeeSize = parseDiaperSize(after: "pee", in: structuredText)
            ?? parseDiaperSize(after: "pee", in: combined)
        let explicitPoopSize = parseDiaperSize(after: "poop", in: structuredText)
            ?? parseDiaperSize(after: "poo", in: structuredText)
            ?? parseDiaperSize(after: "poop", in: combined)
            ?? parseDiaperSize(after: "poo", in: combined)

        let peeSize: DiaperSize?
        let poopSize: DiaperSize?
        if hasPee && hasPoop {
            if explicitPeeSize != nil || explicitPoopSize != nil {
                peeSize = explicitPeeSize ?? .medium
                poopSize = explicitPoopSize ?? .medium
            } else {
                peeSize = detectedSize ?? .medium
                poopSize = detectedSize ?? .medium
            }
        } else {
            peeSize = hasPee ? (explicitPeeSize ?? detectedSize ?? .medium) : nil
            poopSize = hasPoop ? (explicitPoopSize ?? detectedSize ?? .medium) : nil
        }

        return BuiltEvent(
            type: .diaper,
            metadata: .diaper(
                DiaperMetadata(
                    peeSize: peeSize,
                    poopSize: poopSize,
                    rash: rash,
                    poopColor: poopColor,
                    poopConsistency: poopConsistency
                )
            ),
            endedAt: nil,
            notes: notes
        )
    }

    private static func buildMeal(
        startedAt: Date,
        startCondition: String,
        startLocation: String,
        endCondition: String,
        notes: String?,
        timeZone: TimeZone
    ) -> BuiltEvent {
        let combined = [startCondition, startLocation, endCondition].joined(separator: " ").lowercased()

        let slot: MealSlot
        if combined.contains("breakfast") {
            slot = .breakfast
        } else if combined.contains("lunch") {
            slot = .lunch
        } else if combined.contains("dinner") {
            slot = .dinner
        } else if combined.contains("snack") {
            slot = .snack
        } else {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let hour = calendar.component(.hour, from: startedAt)
            if hour < 10 { slot = .breakfast }
            else if hour < 15 { slot = .lunch }
            else if hour < 17 { slot = .snack }
            else { slot = .dinner }
        }

        let portion: PortionEaten?
        if combined.contains("most") || combined.contains("all") || combined.contains("loved") {
            portion = .most
        } else if combined.contains("some") || combined.contains("half") || combined.contains("liked") {
            portion = .some
        } else if combined.contains("none") || combined.contains("refused") || combined.contains("disliked") {
            portion = PortionEaten.none
        } else {
            portion = nil
        }

        // Preserve food description from `startCondition` or `notes`.
        let foodFromCondition: String? = {
            let trimmed = startCondition.trimmingCharacters(in: .whitespacesAndNewlines)
            let lowered = trimmed.lowercased()
            guard !trimmed.isEmpty,
                  lowered != "breakfast", lowered != "lunch", lowered != "dinner", lowered != "snack"
            else {
                return nil
            }
            return trimmed
        }()

        let mergedNotes = [foodFromCondition, notes]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        return BuiltEvent(
            type: .meal,
            metadata: .meal(MealMetadata(mealSlot: slot, portionEaten: portion)),
            endedAt: nil,
            notes: nonEmpty(mergedNotes)
        )
    }

    private static func buildMedicine(
        startCondition: String,
        startLocation: String,
        endCondition: String,
        notes: String?
    ) -> BuiltEvent {
        let trimmedStartCond = nonEmpty(startCondition)
        let trimmedStartLoc = nonEmpty(startLocation)
        let trimmedEndCond = nonEmpty(endCondition)

        let rawName: String
        let doseSource: String
        if let startCond = trimmedStartCond,
           looksLikeDose(startCond),
           let startLoc = trimmedStartLoc,
           !looksLikeDose(startLoc)
        {
            rawName = startLoc
            doseSource = startCond
        } else if trimmedStartCond == nil,
                  let startLoc = trimmedStartLoc,
                  !looksLikeDose(startLoc)
        {
            rawName = startLoc
            doseSource = trimmedEndCond ?? ""
        } else {
            rawName = trimmedStartCond ?? trimmedStartLoc ?? "Medicine"
            doseSource = trimmedEndCond ?? trimmedStartLoc ?? ""
        }

        let loweredName = rawName.lowercased()
        let loweredDose = doseSource.lowercased()

        let topicalKeywords = [
            "cream", "ointment", "topical", "lotion", "balm",
            "clotrimazole", "hydrocortisone", "aquaphor", "desitin", "zinc", "mupirocin"
        ]
        let supplementKeywords = [
            "vitamin", "probiotic", "supplement", "iron", "dha", "biogaia"
        ]

        let category: MedicineCategory
        if topicalKeywords.contains(where: { loweredName.contains($0) }) {
            category = .topical
        } else if supplementKeywords.contains(where: { loweredName.contains($0) }) {
            category = .supplement
        } else {
            category = .medicine
        }

        let doseValue = category == .topical ? nil : UnitConversion.parseFlexibleNumber(doseSource)
        let doseUnit: DoseUnit?
        if category == .topical || doseValue == nil {
            doseUnit = nil
        } else if loweredDose.contains("drop") {
            doseUnit = .drops
        } else if loweredDose.contains("mg") {
            doseUnit = .mg
        } else {
            doseUnit = .ml
        }

        return BuiltEvent(
            type: .medicine,
            metadata: .medicine(
                MedicineMetadata(
                    name: rawName,
                    category: category,
                    dose: doseValue,
                    unit: doseUnit
                )
            ),
            endedAt: nil,
            notes: notes
        )
    }

    private static func buildGrowth(
        startCondition: String,
        startLocation: String,
        endCondition: String,
        notes: String?
    ) -> BuiltEvent {
        var parts: [String] = ["Growth"]
        if let weightText = formatGrowthWeight(startCondition) {
            parts.append(weightText)
        }
        if let heightText = formatGrowthHeight(startLocation) {
            parts.append(heightText)
        }
        if let head = nonEmpty(endCondition) {
            parts.append("Head: \(head)")
        }
        if let notes {
            parts.append(notes)
        }
        return BuiltEvent(
            type: .note,
            metadata: .note(NoteMetadata()),
            endedAt: nil,
            notes: parts.joined(separator: " · ")
        )
    }

    private static func buildTemperature(
        startCondition: String,
        startLocation: String,
        endCondition: String,
        notes: String?
    ) -> BuiltEvent {
        var parts: [String] = []
        if let temp = nonEmpty(startCondition) {
            parts.append("Temp: \(temp)")
        } else if let tempLocation = nonEmpty(startLocation) {
            parts.append("Temp: \(tempLocation)")
        } else {
            parts.append("Temp")
        }
        if let endCond = nonEmpty(endCondition) {
            parts.append(endCond)
        }
        if let notes {
            parts.append(notes)
        }
        return BuiltEvent(
            type: .note,
            metadata: .note(NoteMetadata()),
            endedAt: nil,
            notes: parts.joined(separator: " · ")
        )
    }

    private static let maxReasonableDurationMinutes: Double = 10_080.0
    private static let maxReasonableWeightLbs: Double = 500.0

    private static func validatedDurationMinutes(_ value: Double) -> Double? {
        guard value.isFinite, value >= 0, value <= maxReasonableDurationMinutes else {
            return nil
        }
        return value
    }

    private static func buildTummyTime(
        startedAt: Date,
        endedAt: Date?,
        durationMinutes: Double?,
        notes: String?
    ) -> BuiltEvent {
        let effectiveDurationMinutes: Double? = {
            if let durationMinutes, durationMinutes.isFinite, durationMinutes > 0, durationMinutes <= maxReasonableDurationMinutes {
                return durationMinutes
            }
            if let endedAt, endedAt > startedAt {
                let wallMinutes = endedAt.timeIntervalSince(startedAt) / 60.0
                if wallMinutes.isFinite, wallMinutes > 0, wallMinutes <= maxReasonableDurationMinutes {
                    return wallMinutes
                }
            }
            return nil
        }()

        var parts: [String] = ["Tummy time"]
        if let dur = effectiveDurationMinutes, dur.isFinite, dur > 0, dur <= maxReasonableDurationMinutes {
            let roundedMinutes = max(1, Int(dur.rounded()))
            parts.append("\(roundedMinutes) min")
        }
        if let notes {
            parts.append(notes)
        }
        return BuiltEvent(
            type: .note,
            metadata: .note(NoteMetadata()),
            endedAt: endedAt,
            notes: parts.joined(separator: " · ")
        )
    }

    // MARK: - Field Parsing Helpers

    private static func looksLikeDose(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return false }
        guard first.isNumber || first == "." else { return false }
        return UnitConversion.parseFlexibleNumber(trimmed) != nil
    }

    private static func formatGrowthWeight(_ raw: String) -> String? {
        guard let trimmed = nonEmpty(raw) else { return nil }
        let lowered = trimmed.lowercased()
        if lowered.hasSuffix("lbs.oz") {
            let numberPart = String(trimmed.dropLast(6)).trimmingCharacters(in: .whitespacesAndNewlines)
            if let lbs = Double(numberPart), lbs.isFinite, lbs >= 0, lbs <= maxReasonableWeightLbs {
                let totalOz = Int((lbs * 16.0).rounded())
                let wholeLbs = totalOz / 16
                let remOz = totalOz % 16
                if wholeLbs > 0 && remOz > 0 {
                    return "Weight: \(wholeLbs) lb \(remOz) oz"
                } else if wholeLbs > 0 {
                    return "Weight: \(wholeLbs) lb"
                } else {
                    return "Weight: \(remOz) oz"
                }
            }
        }
        return "Weight: \(trimmed)"
    }

    private static func formatGrowthHeight(_ raw: String) -> String? {
        guard let trimmed = nonEmpty(raw) else { return nil }
        let lowered = trimmed.lowercased()
        if lowered.hasSuffix("ft.in") {
            let numberPart = String(trimmed.dropLast(5)).trimmingCharacters(in: .whitespacesAndNewlines)
            if let ft = Double(numberPart), ft.isFinite, ft >= 0 {
                let inches = (ft * 12.0 * 10.0).rounded() / 10.0
                let formatted = FormattingHelpers.formatNumber(inches, maxFractionDigits: 1)
                return "Height: \(formatted) in"
            }
        }
        return "Height: \(trimmed)"
    }

    private static func parsePoopColor(in fields: [String]) -> PoopColor? {
        for field in fields {
            let tokens = field.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
            for token in tokens {
                switch token {
                case "yellow": return .yellow
                case "brown": return .brown
                case "green": return .green
                case "orange": return .orange
                case "black": return .black
                case "red": return .red
                case "pale": return .pale
                default: continue
                }
            }
        }
        return nil
    }

    private static func parsePoopConsistency(in fields: [String]) -> PoopConsistency? {
        for field in fields {
            let tokens = field.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
            for token in tokens {
                switch token {
                case "watery": return .watery
                case "runny": return .runny
                case "seedy": return .seedy
                case "loose", "soft", "mushy", "pasty": return .soft
                case "solid", "firm": return .firm
                case "hard", "pellet", "pellets": return .hard
                case "mucous", "mucus", "mucousy": return .mucousy
                default: continue
                }
            }
        }
        return nil
    }

    private static func parseVolumeFromField(_ field: String) -> (value: Double, unit: VolumeUnit)? {
        let trimmed = field.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let parsed = UnitConversion.parseVolumeAmount(trimmed), let unit = parsed.unit else {
            return nil
        }
        return (parsed.value, unit)
    }

    private static func parseSideDurationSeconds(fields: [String], sideToken: String) -> Int? {
        for raw in fields {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard trimmed.hasSuffix(sideToken) else { continue }
            let core = String(trimmed.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
            if let minutes = parseDurationMinutes(core),
               minutes.isFinite,
               minutes >= 0,
               minutes <= maxReasonableDurationMinutes
            {
                return Int((minutes * 60.0).rounded())
            }
        }
        return nil
    }

    private static func parseDurationMinutes(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return nil }

        // HH:MM or HH:MM:SS
        if trimmed.contains(":") {
            let rawParts = trimmed.split(separator: ":")
            let parts = rawParts.compactMap { Double($0) }
            guard parts.count == rawParts.count, parts.allSatisfy({ $0.isFinite && $0 >= 0 }) else {
                return nil
            }
            if parts.count == 2 {
                return validatedDurationMinutes(parts[0] * 60.0 + parts[1])
            }
            if parts.count == 3 {
                return validatedDurationMinutes(parts[0] * 60.0 + parts[1] + (parts[2] / 60.0))
            }
            return nil
        }

        // "1h 17m" / "15m"
        var totalMinutes = 0.0
        var matched = false
        let tokens = trimmed.split(whereSeparator: \.isWhitespace)
        for token in tokens {
            if token.hasSuffix("h"), let h = Double(token.dropLast()) {
                guard h.isFinite, h >= 0 else { return nil }
                totalMinutes += h * 60.0
                matched = true
            } else if token.hasSuffix("m"), let m = Double(token.dropLast()) {
                guard m.isFinite, m >= 0 else { return nil }
                totalMinutes += m
                matched = true
            }
        }
        if matched {
            return validatedDurationMinutes(totalMinutes)
        }

        guard let rawMinutes = Double(trimmed) else { return nil }
        return validatedDurationMinutes(rawMinutes)
    }

    private static func parseDiaperSize(in text: String) -> DiaperSize? {
        let lowered = text.lowercased()
        if lowered.contains("large") || containsStandaloneToken("l", in: lowered) {
            return .large
        }
        if lowered.contains("medium") || containsStandaloneToken("m", in: lowered) {
            return .medium
        }
        if lowered.contains("small") || containsStandaloneToken("s", in: lowered) {
            return .small
        }
        return nil
    }

    private static func parseDiaperSize(after keyword: String, in text: String) -> DiaperSize? {
        let loweredText = text.lowercased()
        let loweredKeyword = keyword.lowercased()
        guard !loweredKeyword.isEmpty else { return nil }

        var searchStart = loweredText.startIndex
        while searchStart < loweredText.endIndex,
              let range = loweredText.range(of: loweredKeyword, range: searchStart..<loweredText.endIndex)
        {
            searchStart = range.upperBound

            if range.lowerBound > loweredText.startIndex {
                let before = loweredText[loweredText.index(before: range.lowerBound)]
                if before.isLetter || before.isNumber {
                    continue
                }
            }
            if range.upperBound < loweredText.endIndex {
                let after = loweredText[range.upperBound]
                if after.isLetter || after.isNumber {
                    continue
                }
            }

            var idx = range.upperBound
            while idx < loweredText.endIndex {
                let ch = loweredText[idx]
                if ch.isWhitespace || ch == ":" || ch == "-" || ch == "=" {
                    idx = loweredText.index(after: idx)
                } else {
                    break
                }
            }

            let tokenStart = idx
            while idx < loweredText.endIndex {
                let ch = loweredText[idx]
                if ch.isLetter || ch.isNumber {
                    idx = loweredText.index(after: idx)
                } else {
                    break
                }
            }

            guard tokenStart < idx else { continue }
            let token = String(loweredText[tokenStart..<idx])
            if let size = parseDiaperSizeToken(token) {
                return size
            }
        }
        return nil
    }

    private static func parseDiaperSizeToken(_ token: String) -> DiaperSize? {
        switch token.lowercased() {
        case "small", "s":
            return .small
        case "medium", "m":
            return .medium
        case "large", "l":
            return .large
        default:
            return nil
        }
    }

    private static func containsStandaloneToken(_ token: String, in text: String) -> Bool {
        let words = text.split { !$0.isLetter && !$0.isNumber }
        return words.contains { $0 == token }
    }

    private struct TimestampParser {
        private static let formats: [String] = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "yyyy/MM/dd HH:mm:ss",
            "yyyy/MM/dd HH:mm",
            "MM/dd/yyyy hh:mm a",
            "MM/dd/yyyy h:mm a",
            "M/d/yyyy h:mm a",
            "MM/dd/yyyy HH:mm:ss",
            "MM/dd/yyyy HH:mm"
        ]

        private let formatters: [DateFormatter]
        private var preferredIndex: Int?

        init(timeZone: TimeZone) {
            let locale = Locale(identifier: "en_US_POSIX")
            let calendar = Calendar(identifier: .gregorian)
            self.formatters = Self.formats.map { format in
                let formatter = DateFormatter()
                formatter.locale = locale
                formatter.calendar = calendar
                formatter.timeZone = timeZone
                formatter.dateFormat = format
                return formatter
            }
            self.preferredIndex = nil
        }

        mutating func parse(_ raw: String) -> Date? {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }

            if trimmed.contains("T") || trimmed.contains("t") || trimmed.hasSuffix("Z") {
                if let iso = BlythesLifeJSONCoding.parseISO8601(trimmed) {
                    return iso
                }
            }

            if let idx = preferredIndex, let parsed = formatters[idx].date(from: trimmed) {
                return parsed
            }

            for (idx, formatter) in formatters.enumerated() where idx != preferredIndex {
                if let parsed = formatter.date(from: trimmed) {
                    preferredIndex = idx
                    return parsed
                }
            }

            if let iso = BlythesLifeJSONCoding.parseISO8601(trimmed) {
                return iso
            }
            return nil
        }
    }

    private static func nonEmpty(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func stripUTF8BOM(_ input: String) -> String {
        if input.hasPrefix("\u{FEFF}") {
            return String(input.dropFirst())
        }
        return input
    }

    // MARK: - RFC 4180 CSV Parsing

    private static func parseCSVRows(_ input: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false
        var index = input.startIndex

        while index < input.endIndex {
            let ch = input[index]
            if inQuotes {
                if ch == "\"" {
                    let next = input.index(after: index)
                    if next < input.endIndex && input[next] == "\"" {
                        currentField.append("\"")
                        index = input.index(after: next)
                        continue
                    } else {
                        inQuotes = false
                    }
                } else {
                    currentField.append(ch)
                }
            } else {
                switch ch {
                case "\"":
                    inQuotes = true
                case ",":
                    currentRow.append(currentField)
                    currentField = ""
                case "\r":
                    let next = input.index(after: index)
                    if next < input.endIndex && input[next] == "\n" {
                        index = next
                    }
                    currentRow.append(currentField)
                    rows.append(currentRow)
                    currentRow = []
                    currentField = ""
                case "\n":
                    currentRow.append(currentField)
                    rows.append(currentRow)
                    currentRow = []
                    currentField = ""
                default:
                    currentField.append(ch)
                }
            }
            index = input.index(after: index)
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField)
            rows.append(currentRow)
        }
        return rows
    }

    private struct ColumnMap {
        enum Key {
            case type, start, end, duration, startCondition, startLocation, endCondition, endLocation, notes
        }

        private let indices: [Key: Int]

        init(header: [String]) {
            var map: [Key: Int] = [:]
            for (idx, rawCol) in header.enumerated() {
                let col = rawCol.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                switch col {
                case "type": map[.type] = idx
                case "start": map[.start] = idx
                case "end": map[.end] = idx
                case "duration": map[.duration] = idx
                case "start condition": map[.startCondition] = idx
                case "start location": map[.startLocation] = idx
                case "end condition": map[.endCondition] = idx
                case "end location": map[.endLocation] = idx
                case "notes", "note": map[.notes] = idx
                default: break
                }
            }
            // Positional fallback for standard 8-column Huckleberry header
            if map[.type] == nil { map[.type] = 0 }
            if map[.start] == nil { map[.start] = 1 }
            if map[.end] == nil { map[.end] = 2 }
            if map[.duration] == nil { map[.duration] = 3 }
            if map[.startCondition] == nil { map[.startCondition] = 4 }
            if map[.startLocation] == nil { map[.startLocation] = 5 }
            if map[.endCondition] == nil { map[.endCondition] = 6 }
            if map[.notes] == nil { map[.notes] = header.count >= 9 ? 8 : 7 }
            self.indices = map
        }

        func value(in row: [String], key: Key) -> String {
            guard let idx = indices[key], idx >= 0, idx < row.count else {
                return ""
            }
            return row[idx].trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}
