import BlythesLifeShared
import Foundation

/// Calm, sentence-case copy and time/volume formatters matching the Blythe's Life design system.
/// Uses middle dot (`·`), en dash (`–`), zero exclamation marks, and zero emoji.
public enum FormattingHelpers: Sendable {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    private static func safeRoundedInt(_ value: Double, min minVal: Int = 0, max maxVal: Int = 1_000_000) -> Int {
        guard value.isFinite else { return minVal }
        let clamped = Swift.min(Swift.max(value, Double(minVal)), Double(maxVal))
        return Int(clamped.rounded())
    }

    /// Formats a local clock timestamp such as `"10:45 AM"` or `"6:45 AM"`.
    public static func formatClock(_ date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour24 = components.hour ?? 0
        let minute = components.minute ?? 0
        let hour12 = ((hour24 + 11) % 12) + 1
        let meridiem = hour24 < 12 ? "AM" : "PM"
        let paddedMinute = minute < 10 ? "0\(minute)" : "\(minute)"
        return "\(hour12):\(paddedMinute) \(meridiem)"
    }

    /// Formats a minutes-since-midnight value such as `990` -> `"4:30 PM"`.
    public static func formatMinutesFromMidnight(_ minutes: Int) -> String {
        let normalized = ((minutes % 1440) + 1440) % 1440
        let hour24 = normalized / 60
        let minute = normalized % 60
        let hour12 = ((hour24 + 11) % 12) + 1
        let meridiem = hour24 < 12 ? "AM" : "PM"
        let paddedMinute = minute < 10 ? "0\(minute)" : "\(minute)"
        return "\(hour12):\(paddedMinute) \(meridiem)"
    }

    /// Formats a time range with shared meridiem collapsed: `"9:15 – 10:32 AM"` or `"7:10 PM – 6:45 AM"`.
    public static func formatRange(_ start: Date, _ end: Date, timeZone: TimeZone = .current) -> String {
        let startClock = formatClock(start, timeZone: timeZone)
        let endClock = formatClock(end, timeZone: timeZone)
        if startClock.suffix(2) == endClock.suffix(2) {
            let trimmedStart = startClock.dropLast(3)
            return "\(trimmedStart) – \(endClock)"
        }
        return "\(startClock) – \(endClock)"
    }

    /// Formats a scanned paper sheet's relative date and clock label so older persisted sheets
    /// never stay frozen on `"Today"`:
    /// - Same calendar day: `"Today, 12:50 PM"`
    /// - Previous calendar day: `"Yesterday, 5:00 PM"`
    /// - Earlier in the same year: `"Wed, Dec 9 · 5:00 PM"`
    /// - Prior year: `"Dec 9, 2025 · 5:00 PM"`
    public static func formatSheetDateLabel(
        _ date: Date,
        relativeTo now: Date,
        timeZone: TimeZone = .current
    ) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let clock = formatClock(date, timeZone: timeZone)

        if calendar.isDate(date, inSameDayAs: now) {
            return "Today, \(clock)"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday)
        {
            return "Yesterday, \(clock)"
        }

        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.dateFormat = sameYear ? "EEE, MMM d" : "MMM d, yyyy"
        return "\(formatter.string(from: date)) · \(clock)"
    }

    /// Formats a minute duration such as `"2h 22m"` or `"34m"`.
    public static func formatDuration(minutes: Double) -> String {
        let total = safeRoundedInt(minutes, min: 0)
        let hours = total / 60
        let remainder = total % 60
        if hours > 0 {
            return "\(hours)h \(remainder)m"
        }
        return "\(remainder)m"
    }

    /// Formats a live timer duration in `M:SS`, such as `"4:08"` or `"0:00"`.
    public static func formatMMSS(seconds: Int) -> String {
        let clamped = max(0, seconds)
        let mins = clamped / 60
        let secs = clamped % 60
        let paddedSecs = secs < 10 ? "0\(secs)" : "\(secs)"
        return "\(mins):\(paddedSecs)"
    }

    /// Formats wake windows & nap caps cleanly using typographic fractions:
    /// `150` -> `"2½h"`, `195` -> `"3¼h"`, `180` -> `"3h"`, `165` -> `"2¾h"`, `90` -> `"90m"`.
    public static func formatWakeWindowFraction(minutes: Int) -> String {
        let clamped = max(0, minutes)
        if clamped <= 90 {
            return "\(clamped)m"
        }
        let hours = clamped / 60
        let remainder = clamped % 60
        switch remainder {
        case 0:
            return "\(hours)h"
        case 15:
            return "\(hours)¼h"
        case 30:
            return "\(hours)½h"
        case 45:
            return "\(hours)¾h"
        default:
            return "\(hours)h \(remainder)m"
        }
    }

    /// Formats a decimal without trailing `.0` zeros (`3.25` -> `"3.25"`, `4.0` -> `"4"`, `2.50` -> `"2.5"`).
    public static func formatNumber(_ value: Double, maxFractionDigits: Int = 2) -> String {
        let safe = value.isFinite ? (value == 0 ? 0 : value) : 0
        let formatter = NumberFormatter()
        formatter.locale = posixLocale
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = maxFractionDigits
        formatter.usesGroupingSeparator = false
        return formatter.string(from: NSNumber(value: safe)) ?? "\(safe)"
    }

    /// Formats a bottle or pump volume (`3.25 oz`, `95 mL`, `4 oz`), stripping trailing `.0`.
    public static func formatAmount(_ value: Double, unit: VolumeUnit) -> String {
        switch unit {
        case .oz:
            return "\(formatNumber(value, maxFractionDigits: 2)) oz"
        case .ml:
            return "\(formatNumber(value, maxFractionDigits: 1)) mL"
        }
    }

    /// Formats a signed duration delta such as `"+35m"`, `"-1h 10m"`, or `"+2h 5m"`.
    /// Returns `nil` when the rounded magnitude is less than 1 minute.
    public static func formatSignedDurationDelta(minutes: Double) -> String? {
        guard minutes.isFinite else { return nil }
        let rounded = safeRoundedInt(minutes, min: -1_000_000, max: 1_000_000)
        guard abs(rounded) >= 1 else { return nil }
        let sign = rounded > 0 ? "+" : "-"
        let magnitude = abs(rounded)
        let hours = magnitude / 60
        let remainder = magnitude % 60
        if hours > 0 {
            return remainder > 0 ? "\(sign)\(hours)h \(remainder)m" : "\(sign)\(hours)h"
        }
        return "\(sign)\(remainder)m"
    }

    /// Formats a signed volume delta such as `"+1.4 oz"` or `"-25 mL"`.
    /// Returns `nil` when the rounded value is zero.
    public static func formatSignedAmountDelta(_ value: Double, unit: VolumeUnit) -> String? {
        guard value.isFinite else { return nil }
        let sign = value >= 0 ? "+" : "-"
        switch unit {
        case .oz:
            let roundedAbs = (abs(value) * 10.0).rounded() / 10.0
            guard roundedAbs > 0 else { return nil }
            return "\(sign)\(formatNumber(roundedAbs, maxFractionDigits: 1)) oz"
        case .ml:
            let roundedAbs = abs(value).rounded()
            guard roundedAbs > 0 else { return nil }
            return "\(sign)\(formatNumber(roundedAbs, maxFractionDigits: 0)) mL"
        }
    }

    /// Formats a signed per-day count delta such as `"+0.8/d"` or `"-1.2/d"`.
    /// Returns `nil` when `abs(value) < 0.05`.
    public static func formatSignedCountDelta(_ value: Double) -> String? {
        guard value.isFinite, abs(value) >= 0.05 else { return nil }
        let roundedAbs = (abs(value) * 10.0).rounded() / 10.0
        guard roundedAbs > 0 else { return nil }
        let sign = value > 0 ? "+" : "-"
        return "\(sign)\(formatNumber(roundedAbs, maxFractionDigits: 1))/d"
    }

    /// Formats a whole-number percentage such as `"72%"`.
    public static func formatPercent(_ value: Double) -> String {
        let safe = value.isFinite ? value : 0
        let rounded = safeRoundedInt(safe, min: -1_000_000, max: 1_000_000)
        return "\(rounded)%"
    }

    /// Formats an 8-character invite code as `"XXXX-XXXX"` or a legacy 6-digit invite code as `"XXX XXX"`.
    public static func formatInviteCode(_ code: String?) -> String {
        guard let code else { return "—" }
        let cleaned = code
            .filter { !$0.isWhitespace && $0 != "-" }
            .uppercased()
        guard !cleaned.isEmpty else { return "—" }
        if cleaned.count == 8 {
            let mid = cleaned.index(cleaned.startIndex, offsetBy: 4)
            return "\(cleaned[..<mid])-\(cleaned[mid...])"
        }
        if cleaned.count == 6 {
            let mid = cleaned.index(cleaned.startIndex, offsetBy: 3)
            return "\(cleaned[..<mid]) \(cleaned[mid...])"
        }
        return cleaned
    }

    /// Formats a calm relative expiry countdown such as `"Expires in 23h"`, `"Expires in 45m"`, or `"Expired"`.
    public static func formatExpiryCountdown(_ expiresAt: Date, asOf now: Date) -> String {
        let remainingSeconds = expiresAt.timeIntervalSince(now)
        guard remainingSeconds.isFinite, remainingSeconds > 0 else {
            return "Expired"
        }
        if remainingSeconds >= 3600 {
            let hours = safeRoundedInt((remainingSeconds / 3600.0).rounded(.down), min: 1)
            return "Expires in \(hours)h"
        }
        let minutes = safeRoundedInt((remainingSeconds / 60.0).rounded(.down), min: 1)
        return "Expires in \(minutes)m"
    }

    /// Formats the Today screen date header (e.g. `"Wednesday, Nov 25"`).
    public static func formatHeaderDate(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    /// Formats a 7-day Rhythm week range header (e.g. `"Nov 19 – 25"`, `"Nov 28 – Dec 4"`,
    /// `"Dec 15 – 21, 2025"`, `"Nov 28 – Dec 4, 2025"`, or `"Dec 28, 2025 – Jan 3, 2026"`).
    public static func formatWeekRange(
        start: Date,
        end: Date,
        timeZone: TimeZone = .current,
        referenceDate: Date? = nil
    ) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let monthDay = DateFormatter()
        monthDay.locale = posixLocale
        monthDay.calendar = calendar
        monthDay.timeZone = timeZone
        monthDay.dateFormat = "MMM d"

        let startComps = calendar.dateComponents([.year, .month, .day], from: start)
        let endComps = calendar.dateComponents([.year, .month, .day], from: end)
        let refYear = referenceDate.flatMap { calendar.dateComponents([.year], from: $0).year }

        if let startYear = startComps.year, let endYear = endComps.year, startYear != endYear {
            return "\(monthDay.string(from: start)), \(startYear) – \(monthDay.string(from: end)), \(endYear)"
        }

        if let refYear, let startYear = startComps.year, startYear != refYear {
            if startComps.month == endComps.month, let endDay = endComps.day {
                return "\(monthDay.string(from: start)) – \(endDay), \(startYear)"
            }
            return "\(monthDay.string(from: start)) – \(monthDay.string(from: end)), \(startYear)"
        }

        if startComps.month == endComps.month, let endDay = endComps.day {
            return "\(monthDay.string(from: start)) – \(endDay)"
        }
        return "\(monthDay.string(from: start)) – \(monthDay.string(from: end))"
    }

    /// Formats a calendar month and year header (e.g. `"November 2026"`).
    public static func formatMonthYear(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    /// Formats a calendar year header (e.g. `"2026"`).
    public static func formatYear(_ date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = posixLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }

    /// Computes a calm age string from `YYYY-MM-DD` (e.g. `"8 months"`).
    public static func formatAge(birthDate: String?, asOf referenceDate: Date, timeZone: TimeZone = .current) -> String {
        guard let birthDate else { return "" }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = birthDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let born = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else {
            return ""
        }
        let comps = calendar.dateComponents([.year, .month, .day], from: born, to: referenceDate)
        let totalMonths = max(0, (comps.year ?? 0) * 12 + (comps.month ?? 0))
        if totalMonths == 0 {
            let days = max(0, comps.day ?? 0)
            let weeks = days / 7
            if weeks >= 2 {
                return "\(weeks) weeks"
            }
            return days == 1 ? "1 day" : "\(days) days"
        }
        if totalMonths < 24 {
            return totalMonths == 1 ? "1 month" : "\(totalMonths) months"
        }
        let years = totalMonths / 12
        let remMonths = totalMonths % 12
        if remMonths == 0 {
            return years == 1 ? "1 year" : "\(years) years"
        }
        return "\(years)y \(remMonths)m"
    }

    /// Formats a breast side label (`"Left side"`, `"Right side"`, `"Both sides"`).
    public static func formatSide(_ side: BreastSide) -> String {
        switch side {
        case .left: "Left side"
        case .right: "Right side"
        case .both: "Both sides"
        }
    }

    /// Formats a canonical solid-meal slot label (`"Breakfast"`, `"Lunch"`, `"Dinner"`, `"Snack"`).
    public static func formatMealSlot(_ slot: MealSlot) -> String {
        switch slot {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        case .snack: "Snack"
        }
    }

    /// Formats an optional diaper poop color label (`"Yellow"`, `"Brown"`, `"Green"`, `"Orange"`, `"Black"`, `"Red"`, `"Pale"`).
    public static func formatPoopColor(_ color: PoopColor) -> String {
        switch color {
        case .yellow: "Yellow"
        case .brown: "Brown"
        case .green: "Green"
        case .orange: "Orange"
        case .black: "Black"
        case .red: "Red"
        case .pale: "Pale"
        }
    }

    /// Formats an optional diaper poop consistency label (`"Watery"`, `"Runny"`, `"Seedy"`, `"Soft"`, `"Firm"`, `"Hard"`, `"Mucousy"`).
    public static func formatPoopConsistency(_ consistency: PoopConsistency) -> String {
        switch consistency {
        case .watery: "Watery"
        case .runny: "Runny"
        case .seedy: "Seedy"
        case .soft: "Soft"
        case .firm: "Firm"
        case .hard: "Hard"
        case .mucousy: "Mucousy"
        }
    }

    /// Returns the display title for a logged event, matching the design system voice.
    public static func eventTitle(_ event: EventDTO, napNumber: Int? = nil) -> String {
        switch event.metadata {
        case .sleep(let meta):
            if meta.sleepType == .night {
                return "Night sleep"
            }
            if let napNumber {
                return "Nap \(napNumber)"
            }
            return "Nap"
        case .feeding(let meta):
            return meta.method == .breast ? "Nursing" : "Bottle"
        case .pump:
            return "Pump"
        case .diaper:
            return "Diaper"
        case .meal(let meta):
            if let slot = meta.mealSlot {
                return formatMealSlot(slot)
            }
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: event.timezone) ?? .current
            let inferredSlot = MealSlotClassifier.classify(date: event.startedAt, calendar: calendar)
            return formatMealSlot(inferredSlot)
        case .bath:
            return "Bath"
        case .medicine(let meta):
            let trimmed = meta.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Meds & care" : trimmed
        case .note:
            return "Note"
        }
    }

    /// Returns the calm single-line event detail subtitle matching the design system voice.
    public static func eventDetail(
        _ event: EventDTO,
        preferredUnit: VolumeUnit = .oz,
        timeZone: TimeZone? = nil
    ) -> String {
        let tz = timeZone ?? TimeZone(identifier: event.timezone) ?? .current
        let noteText = event.notes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let nonEmptyNote = (noteText?.isEmpty == false) ? noteText : nil

        switch event.metadata {
        case .sleep(let meta):
            var parts: [String] = []
            if let endedAt = event.endedAt {
                let minutes = max(0, endedAt.timeIntervalSince(event.startedAt) / 60.0)
                parts.append(formatRange(event.startedAt, endedAt, timeZone: tz))
                parts.append(formatDuration(minutes: minutes))
            } else {
                parts.append("Since \(formatClock(event.startedAt, timeZone: tz))")
            }
            if let location = meta.location {
                parts.append(location.rawValue.capitalized)
            }
            return parts.joined(separator: " · ")

        case .feeding(let meta):
            if meta.method == .breast {
                let leftSec = meta.leftDurationSeconds ?? 0
                let rightSec = meta.rightDurationSeconds ?? 0
                let fallbackMinutes: Double = {
                    if let durationMinutes = meta.durationMinutes {
                        return durationMinutes
                    }
                    if let endedAt = event.endedAt {
                        return max(0, endedAt.timeIntervalSince(event.startedAt) / 60.0)
                    }
                    return Double(leftSec + rightSec) / 60.0
                }()
                let endedSuffix: String = {
                    guard let last = meta.lastSide, last == .left || last == .right else {
                        return ""
                    }
                    return " · Ended \(last == .left ? "left" : "right")"
                }()
                if leftSec > 0 && rightSec > 0 {
                    let lm = safeRoundedInt(Double(leftSec) / 60.0, min: 1)
                    let rm = safeRoundedInt(Double(rightSec) / 60.0, min: 1)
                    let total = max(safeRoundedInt(fallbackMinutes, min: 0), lm + rm)
                    return "\(total)m · Left \(lm)m, Right \(rm)m\(endedSuffix)"
                }
                let total = safeRoundedInt(fallbackMinutes, min: 1)
                let side = meta.side ?? (leftSec > 0 ? .left : (rightSec > 0 ? .right : .both))
                let suffix = (side == .both) ? endedSuffix : ""
                return "\(total)m · \(formatSide(side))\(suffix)"
            }

            let amountText: String
            if let amountMl = meta.amountMl {
                let displayValue = preferredUnit == .oz ? UnitConversion.mlToOz(amountMl) : amountMl
                amountText = formatAmount(displayValue, unit: preferredUnit)
            } else {
                amountText = formatAmount(0, unit: preferredUnit)
            }
            let substanceText: String = switch meta.substance {
            case .formula: "formula"
            case .breastMilk: "breast milk"
            case .mixed: "mixed"
            }
            return "\(amountText) \(substanceText)"

        case .pump(let meta):
            var parts: [String] = []
            let leftSec = meta.leftDurationSeconds ?? 0
            let rightSec = meta.rightDurationSeconds ?? 0
            let durationMins: Double? = {
                if let explicit = meta.durationMinutes, explicit > 0 {
                    return explicit
                }
                if let endedAt = event.endedAt {
                    let wall = endedAt.timeIntervalSince(event.startedAt) / 60.0
                    if wall > 0 {
                        return wall
                    }
                }
                let maxSideSec = max(leftSec, rightSec)
                if maxSideSec > 0 {
                    return Double(maxSideSec) / 60.0
                }
                return nil
            }()

            if let amountMl = meta.amountMl {
                let displayValue = preferredUnit == .oz ? UnitConversion.mlToOz(amountMl) : amountMl
                parts.append(formatAmount(displayValue, unit: preferredUnit))
            } else if durationMins == nil {
                parts.append(formatAmount(0, unit: preferredUnit))
            }

            if let mins = durationMins {
                parts.append("\(safeRoundedInt(mins, min: 1))m")
            }

            let hasSplitAmounts = (meta.leftAmountMl ?? 0) > 0 && (meta.rightAmountMl ?? 0) > 0
            let leftMin = leftSec > 0 ? safeRoundedInt(Double(leftSec) / 60.0, min: 1) : nil
            let rightMin = rightSec > 0 ? safeRoundedInt(Double(rightSec) / 60.0, min: 1) : nil
            let hasDistinctBothDurations: Bool = {
                guard let leftMin, let rightMin else { return false }
                return leftMin != rightMin
            }()

            if meta.side == .both && (hasSplitAmounts || hasDistinctBothDurations) {
                if hasSplitAmounts, let leftAmountMl = meta.leftAmountMl, let rightAmountMl = meta.rightAmountMl {
                    let leftValue = preferredUnit == .oz ? UnitConversion.mlToOz(leftAmountMl) : leftAmountMl
                    let rightValue = preferredUnit == .oz ? UnitConversion.mlToOz(rightAmountMl) : rightAmountMl
                    let leftAmt = formatAmount(leftValue, unit: preferredUnit)
                    let rightAmt = formatAmount(rightValue, unit: preferredUnit)
                    if hasDistinctBothDurations, let leftMin, let rightMin {
                        parts.append("L \(leftAmt) (\(leftMin)m), R \(rightAmt) (\(rightMin)m)")
                    } else {
                        parts.append("L \(leftAmt), R \(rightAmt)")
                    }
                } else if hasDistinctBothDurations, let leftMin, let rightMin {
                    parts.append("L \(leftMin)m, R \(rightMin)m")
                } else {
                    parts.append(formatSide(meta.side))
                }
            } else {
                parts.append(formatSide(meta.side))
            }
            return parts.joined(separator: " · ")

        case .diaper(let meta):
            var parts: [String] = []
            if let pee = meta.peeSize {
                parts.append("Pee \(pee.shortLabel)")
            }
            if let poop = meta.poopSize {
                let traits = [
                    meta.poopColor.map(formatPoopColor),
                    meta.poopConsistency.map(formatPoopConsistency)
                ].compactMap { $0 }
                if traits.isEmpty {
                    parts.append("Poop \(poop.shortLabel)")
                } else {
                    parts.append("Poop \(poop.shortLabel) (\(traits.joined(separator: ", ")))")
                }
            }
            if meta.rash {
                parts.append("Rash")
            }
            return parts.isEmpty ? "Dry" : parts.joined(separator: " · ")

        case .meal(let meta):
            var parts: [String] = []
            if let nonEmptyNote {
                parts.append(nonEmptyNote)
            }
            if let portion = meta.portionEaten {
                let portionLabel: String = switch portion {
                case .none: "None eaten"
                case .some: "Some eaten"
                case .most: "Most eaten"
                }
                parts.append(portionLabel)
            }
            return parts.isEmpty ? "Logged" : parts.joined(separator: " · ")

        case .bath(let meta):
            var parts = [meta.washedHair ? "Hair shampooed" : "No shampoo"]
            if let nonEmptyNote {
                parts.append(nonEmptyNote)
            }
            return parts.joined(separator: " · ")

        case .medicine(let meta):
            if meta.category == .topical {
                var parts = ["Topical"]
                if let nonEmptyNote {
                    parts.append(nonEmptyNote)
                }
                return parts.joined(separator: " · ")
            }
            guard let doseValue = meta.dose else {
                var parts = [meta.category.rawValue.capitalized]
                if let nonEmptyNote {
                    parts.append(nonEmptyNote)
                }
                return parts.joined(separator: " · ")
            }
            let doseNumber = formatNumber(doseValue, maxFractionDigits: 2)
            let unitLabel = formatDoseUnit(dose: doseValue, unit: meta.unit)
            let doseSegment = unitLabel.isEmpty ? doseNumber : "\(doseNumber) \(unitLabel)"
            return "\(doseSegment) · \(meta.category.rawValue)"

        case .note:
            return nonEmptyNote ?? "No text"
        }
    }

    public static func formatDoseUnit(dose: Double, unit: DoseUnit?) -> String {
        guard let unit else { return "" }
        switch unit {
        case .ml: return "mL"
        case .drops: return abs(dose - 1.0) < 0.0001 ? "drop" : "drops"
        case .mg: return "mg"
        }
    }
}
