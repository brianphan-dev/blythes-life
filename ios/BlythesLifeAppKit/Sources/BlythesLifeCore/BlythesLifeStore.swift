import BlythesLifeShared
import Foundation
import Observation
#if os(iOS) && canImport(UIKit)
import UIKit
#endif

// MARK: - View Models & Supporting State

/// High-level onboarding and authentication lifecycle stage for the root app shell.
public enum AppSessionStage: String, Codable, Sendable, Equatable {
    case signedOut
    case needsHouseholdSetup
    case awaitingApproval
    case ready
}

public enum SyncStatus: Sendable, Equatable {
    case localOnly
    case synced(Date)
    case syncing
    case offline(pendingCount: Int)
    case error(String)
}

public struct ToastState: Identifiable, Sendable, Equatable {
    public var id: UUID
    public var message: String
    public var canUndo: Bool

    public init(id: UUID = UUID(), message: String, canUndo: Bool) {
        self.id = id
        self.message = message
        self.canUndo = canUndo
    }
}

public enum NapCardMode: String, Sendable, Equatable {
    case awake
    case asleep
}

public struct NapCardViewModel: Sendable, Equatable {
    public var mode: NapCardMode
    public var label: String
    public var elapsedText: String
    public var progress: Double
    public var isOver: Bool
    public var captionPrefix: String
    public var highlightedClockTime: String?
    public var captionSuffix: String?
    public var primaryActionLabel: String
    public var secondaryActionLabel: String
    public var prediction: NextNapPrediction?

    public init(
        mode: NapCardMode,
        label: String,
        elapsedText: String,
        progress: Double,
        isOver: Bool,
        captionPrefix: String,
        highlightedClockTime: String?,
        captionSuffix: String?,
        primaryActionLabel: String,
        secondaryActionLabel: String,
        prediction: NextNapPrediction? = nil
    ) {
        self.mode = mode
        self.label = label
        self.elapsedText = elapsedText
        self.progress = progress
        self.isOver = isOver
        self.captionPrefix = captionPrefix
        self.highlightedClockTime = highlightedClockTime
        self.captionSuffix = captionSuffix
        self.primaryActionLabel = primaryActionLabel
        self.secondaryActionLabel = secondaryActionLabel
        self.prediction = prediction
    }

    public var isAsleep: Bool {
        mode == .asleep
    }

    public var fullCaption: String {
        captionPrefix + (highlightedClockTime ?? "") + (captionSuffix ?? "")
    }
}

public struct GlanceSummary: Sendable, Equatable {
    public var title: String
    public var elapsedText: String
    public var subtitle: String
    public var isNursing: Bool
    public var event: EventDTO?

    public init(
        title: String,
        elapsedText: String,
        subtitle: String,
        isNursing: Bool = false,
        event: EventDTO? = nil
    ) {
        self.title = title
        self.elapsedText = elapsedText
        self.subtitle = subtitle
        self.isNursing = isNursing
        self.event = event
    }
}

public struct LastNursingSideInfo: Sendable, Equatable {
    public var side: BreastSide
    public var at: Date

    public init(side: BreastSide, at: Date) {
        self.side = side
        self.at = at
    }
}

public struct RhythmSweetSpotViewModel: Sendable, Equatable {
    public var title: String
    public var primaryValue: String
    public var subtitle: String
    public var progress: Double?
    public var isOver: Bool
    public var sweetSpotPrefix: String?
    public var highlightedClockTime: String?
    public var sweetSpotSuffix: String?
    public var isNursing: Bool
    public var suggestedMealSlot: MealSlot?

    public init(
        title: String,
        primaryValue: String,
        subtitle: String,
        progress: Double? = nil,
        isOver: Bool = false,
        sweetSpotPrefix: String? = nil,
        highlightedClockTime: String? = nil,
        sweetSpotSuffix: String? = nil,
        isNursing: Bool = false,
        suggestedMealSlot: MealSlot? = nil
    ) {
        self.title = title
        self.primaryValue = primaryValue
        self.subtitle = subtitle
        self.progress = progress
        self.isOver = isOver
        self.sweetSpotPrefix = sweetSpotPrefix
        self.highlightedClockTime = highlightedClockTime
        self.sweetSpotSuffix = sweetSpotSuffix
        self.isNursing = isNursing
        self.suggestedMealSlot = suggestedMealSlot
    }

    public var fullSweetSpotCaption: String? {
        guard sweetSpotPrefix != nil || highlightedClockTime != nil || sweetSpotSuffix != nil else {
            return nil
        }
        return (sweetSpotPrefix ?? "") + (highlightedClockTime ?? "") + (sweetSpotSuffix ?? "")
    }
}

public struct RhythmSleepSpan: Identifiable, Sendable, Equatable {
    public var id: String
    public var startMinute: Double
    public var endMinute: Double
    public var isLive: Bool
    public var isNap: Bool

    public init(id: String, startMinute: Double, endMinute: Double, isLive: Bool = false, isNap: Bool = true) {
        self.id = id
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.isLive = isLive
        self.isNap = isNap
    }

    public var durationMinutes: Double {
        max(0, endMinute - startMinute)
    }
}

public struct RhythmBottleMark: Identifiable, Sendable, Equatable {
    public var id: String
    public var minute: Double
    public var amountOz: Double
    public var amountMl: Double
    public var substance: FeedingSubstance

    public init(
        id: String,
        minute: Double,
        amountOz: Double,
        amountMl: Double,
        substance: FeedingSubstance
    ) {
        self.id = id
        self.minute = minute
        self.amountOz = amountOz
        self.amountMl = amountMl
        self.substance = substance
    }

    public var isBreastMilk: Bool {
        substance == .breastMilk
    }
}

public struct RhythmNursingSpan: Identifiable, Sendable, Equatable {
    public var id: String
    public var startMinute: Double
    public var durationMinutes: Double
    public var isLive: Bool

    public init(id: String, startMinute: Double, durationMinutes: Double, isLive: Bool = false) {
        self.id = id
        self.startMinute = startMinute
        self.durationMinutes = durationMinutes
        self.isLive = isLive
    }
}

public struct RhythmPumpMark: Identifiable, Sendable, Equatable {
    public var id: String
    public var minute: Double
    public var amountOz: Double
    public var amountMl: Double
    public var durationMinutes: Double?
    public var isLive: Bool

    public init(
        id: String,
        minute: Double,
        amountOz: Double,
        amountMl: Double,
        durationMinutes: Double? = nil,
        isLive: Bool = false
    ) {
        self.id = id
        self.minute = minute
        self.amountOz = amountOz
        self.amountMl = amountMl
        self.durationMinutes = durationMinutes
        self.isLive = isLive
    }
}

public struct RhythmDaySummary: Identifiable, Sendable, Equatable {
    public var id: String
    public var date: Date
    public var weekdayShort: String
    public var weekdayInitial: String
    public var dayNumber: Int
    public var headerLabel: String
    public var isToday: Bool
    public var sleepSpans: [RhythmSleepSpan]
    public var bottleMarks: [RhythmBottleMark]
    public var nursingSpans: [RhythmNursingSpan]
    public var pumpMarks: [RhythmPumpMark]
    public var mealMinutes: [Double]
    public var diaperMinutes: [Double]

    public init(
        id: String,
        date: Date,
        weekdayShort: String,
        weekdayInitial: String,
        dayNumber: Int,
        headerLabel: String,
        isToday: Bool,
        sleepSpans: [RhythmSleepSpan],
        bottleMarks: [RhythmBottleMark],
        nursingSpans: [RhythmNursingSpan],
        pumpMarks: [RhythmPumpMark] = [],
        mealMinutes: [Double],
        diaperMinutes: [Double]
    ) {
        self.id = id
        self.date = date
        self.weekdayShort = weekdayShort
        self.weekdayInitial = weekdayInitial
        self.dayNumber = dayNumber
        self.headerLabel = headerLabel
        self.isToday = isToday
        self.sleepSpans = sleepSpans
        self.bottleMarks = bottleMarks
        self.nursingSpans = nursingSpans
        self.pumpMarks = pumpMarks
        self.mealMinutes = mealMinutes
        self.diaperMinutes = diaperMinutes
    }

    public var totalSleepMinutes: Double {
        sleepSpans.reduce(0) { $0 + $1.durationMinutes }
    }

    public var totalNursingMinutes: Double {
        nursingSpans.reduce(0) { $0 + $1.durationMinutes }
    }

    public var totalBottleOz: Double {
        let sum = bottleMarks.reduce(0) { $0 + $1.amountOz }
        return (sum * 100.0).rounded() / 100.0
    }

    public var totalBottleMl: Double {
        let sum = bottleMarks.reduce(0) { $0 + $1.amountMl }
        return (sum * 10.0).rounded() / 10.0
    }

    public var totalPumpedOz: Double {
        let sum = pumpMarks.reduce(0) { $0 + $1.amountOz }
        return (sum * 100.0).rounded() / 100.0
    }

    public var totalPumpedMl: Double {
        let sum = pumpMarks.reduce(0) { $0 + $1.amountMl }
        return (sum * 10.0).rounded() / 10.0
    }

    public var bottleCount: Int { bottleMarks.count }
    public var nursingCount: Int { nursingSpans.count }
    public var pumpCount: Int { pumpMarks.count }
    public var mealCount: Int { mealMinutes.count }
    public var diaperCount: Int { diaperMinutes.count }
}

// MARK: - BlythesLifeStore

@MainActor
@Observable
public final class BlythesLifeStore {
    public static let defaultBedtimeWakeWindowMinutes: Double = Double(ScheduleConfig.defaultBedtimeWakeWindowMinutes)
    public static let maxEventsPerSyncPush = 300

    public var profile: ProfileDTO
    public var household: HouseholdDTO
    public var currentUserId: UUID
    public var events: [EventDTO] {
        didSet {
            eventsVersion &+= 1
            periodSummaryCache.removeAll(keepingCapacity: true)
        }
    }
    public var activeNapStart: Date?
    public private(set) var activeNapEventId: UUID?
    public var activeNursing: ActiveNursingSession?
    public var activePump: ActivePumpSession?
    public var scannedSheets: [ScannedSheetRecord]
    public var preferredUnit: VolumeUnit
    public var colorModePreference: AppColorModePreference
    public var pumpNotificationSettings: PumpNotificationSettings
    public var pumpNotificationAuthStatus: PumpNotificationAuthorizationStatus
    public var postureOverride: PosturePreviewOverride
    public var now: Date
    public var toast: ToastState?
    public var syncStatus: SyncStatus
    public var sessionStage: AppSessionStage
    public var pendingJoinRequest: HouseholdJoinRequestDTO?
    public var isDemoPreview: Bool
    public var hasCompletedHouseholdSetup: Bool
    public var isSignedInWithApple: Bool
    public var authEmail: String?
    public var displayName: String?
    public var isProcessingScan: Bool
    public var isAuthenticating: Bool
    public private(set) var isSyncingLiveNapAction: Bool = false
    public var lastSyncError: String?
    public var apiBaseURLString: String
    public private(set) var outbox: [SyncOutboxItem]
    public private(set) var serverWatermark: Date?

    public var outboxCount: Int { outbox.count }

    /// True when the current signed-in user holds the `.owner` role in the active household.
    public var isCurrentUserHouseholdOwner: Bool {
        household.role == .owner
            || household.members?.first(where: { $0.userId == currentUserId })?.role == .owner
    }

    /// Unused, unrevoked, unexpired single-use invites for the active household.
    public var activeHouseholdInvites: [HouseholdInviteDTO] {
        (household.activeInvites ?? [])
            .filter { $0.usedAt == nil && $0.revokedAt == nil && $0.expiresAt > now }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Pending caregiver/partner join requests awaiting owner approval for the active household.
    public var pendingHouseholdJoinRequests: [HouseholdJoinRequestDTO] {
        (household.pendingJoinRequests ?? [])
            .filter { $0.status == .pending }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// True when the user is signed into the live backend and not previewing sample data.
    public var isLiveSession: Bool {
        isSignedInWithApple && !isDemoPreview && apiClient != nil
    }

    /// True when a live backend client is configured and the store holds active auth credentials.
    public var hasLiveSession: Bool {
        apiClient != nil && isSignedInWithApple && !isDemoPreview && (accessToken != nil || refreshToken != nil)
    }

    @ObservationIgnored private let storage: any LocalStateStorage
    @ObservationIgnored private let apiClient: (any BackendAPIProviding)?
    @ObservationIgnored private let tokenStore: any AuthTokenStorage
    @ObservationIgnored private let notificationScheduler: any PumpNotificationScheduling
    @ObservationIgnored private let usesLiveWallClock: Bool
    @ObservationIgnored private var clockOffset: TimeInterval = 0
    @ObservationIgnored private var accessToken: String?
    @ObservationIgnored private var refreshToken: String?
    @ObservationIgnored private var inFlightRefreshTask: Task<String, Error>?
    @ObservationIgnored private var undoAction: (@MainActor () -> Void)?
    @ObservationIgnored private var clockTask: Task<Void, Never>?
    @ObservationIgnored private var toastDismissTask: Task<Void, Never>?
    @ObservationIgnored private var sseTask: Task<Void, Never>?
    @ObservationIgnored private var notificationSyncTask: Task<Void, Never>?
    @ObservationIgnored private var lastPersistError: String?
    @ObservationIgnored private var isFlushingOutbox = false
    @ObservationIgnored private var needsAnotherOutboxFlush = false
    @ObservationIgnored private var hasExplicitFlushRequest = false
    @ObservationIgnored private var outboxFlushWaiters: [CheckedContinuation<Void, Never>] = []
    @ObservationIgnored private var lastPushWatermark: Date? = nil
    @ObservationIgnored private var inFlightResumeTask: Task<Void, Never>?
    @ObservationIgnored private var inFlightResumeToken: UUID?
    @ObservationIgnored private var inFlightPullTask: Task<Void, Never>?
    @ObservationIgnored private var inFlightPullToken: UUID?
    @ObservationIgnored private var needsFollowUpPull: Bool = false
    @ObservationIgnored private var needsForegroundPullBeforeLiveAction: Bool = false

    @MainActor
    private final class TimeoutRaceBox {
        private var continuation: CheckedContinuation<Void, Never>?
        var timeoutTask: Task<Void, Never>?

        init(continuation: CheckedContinuation<Void, Never>) {
            self.continuation = continuation
        }

        func complete() {
            guard let cont = continuation else { return }
            continuation = nil
            timeoutTask?.cancel()
            timeoutTask = nil
            cont.resume()
        }
    }

    private struct PeriodSummaryCacheKey: Hashable {
        let eventsVersion: UInt64
        let period: RhythmPeriod
        let periodStart: Date
        let todayStart: Date
        let timeZoneIdentifier: String
    }

    private static let maxPeriodSummaryCacheEntries = 24
    @ObservationIgnored private var eventsVersion: UInt64 = 0
    @ObservationIgnored private var periodSummaryCache: [PeriodSummaryCacheKey: RhythmPeriodSummary] = [:]

    public init(
        storage: any LocalStateStorage = FileLocalStateStorage(),
        apiClient: (any BackendAPIProviding)? = URLSessionBackendAPIClient(),
        tokenStore: any AuthTokenStorage = KeychainAuthTokenStorage(),
        accessToken: String? = nil,
        refreshToken: String? = nil,
        seedReferenceDate: Date = SampleSeedData.defaultReferenceDate,
        initialNow: Date? = nil,
        autoStartClock: Bool = false,
        notificationScheduler: any PumpNotificationScheduling = UserNotificationPumpScheduler()
    ) {
        self.storage = storage
        self.apiClient = apiClient
        self.tokenStore = tokenStore
        self.notificationScheduler = notificationScheduler
        self.usesLiveWallClock = (apiClient != nil && initialNow == nil)
        self.isProcessingScan = false
        self.isAuthenticating = false
        self.lastSyncError = nil
        self.apiBaseURLString = apiClient?.baseURL.absoluteString
            ?? URLSessionBackendAPIClient.defaultBaseURL.absoluteString
        self.postureOverride = .automatic
        self.toast = nil

        let loadedState: PersistedAppState
        if apiClient != nil {
            if let storedTokens = tokenStore.load() {
                let launchNow = initialNow ?? Date()
                loadedState = (try? storage.load()) ?? SampleSeedData.makeBlankState(referenceDate: launchNow)
                self.accessToken = accessToken ?? storedTokens.accessToken
                self.refreshToken = refreshToken ?? storedTokens.refreshToken
                self.isSignedInWithApple = true
                self.isDemoPreview = false
                self.hasCompletedHouseholdSetup = loadedState.hasCompletedHouseholdSetup
                if loadedState.hasCompletedHouseholdSetup {
                    self.sessionStage = .ready
                    self.pendingJoinRequest = nil
                } else if loadedState.pendingJoinRequest?.status == .pending {
                    self.sessionStage = .awaitingApproval
                    self.pendingJoinRequest = loadedState.pendingJoinRequest
                } else {
                    self.sessionStage = .needsHouseholdSetup
                    self.pendingJoinRequest = nil
                }
                self.now = launchNow
                self.syncStatus = loadedState.hasCompletedHouseholdSetup ? .syncing : .localOnly
            } else if let accessToken {
                let launchNow = initialNow ?? seedReferenceDate
                loadedState = (try? storage.load()) ?? SampleSeedData.makeBlankState(referenceDate: launchNow)
                self.accessToken = accessToken
                self.refreshToken = refreshToken
                self.isSignedInWithApple = true
                self.isDemoPreview = false
                self.hasCompletedHouseholdSetup = loadedState.hasCompletedHouseholdSetup
                if loadedState.hasCompletedHouseholdSetup {
                    self.sessionStage = .ready
                    self.pendingJoinRequest = nil
                } else if loadedState.pendingJoinRequest?.status == .pending {
                    self.sessionStage = .awaitingApproval
                    self.pendingJoinRequest = loadedState.pendingJoinRequest
                } else {
                    self.sessionStage = .needsHouseholdSetup
                    self.pendingJoinRequest = nil
                }
                self.now = launchNow
                if let watermark = loadedState.serverWatermark {
                    self.syncStatus = .synced(watermark)
                } else if !loadedState.outbox.isEmpty {
                    self.syncStatus = .offline(pendingCount: loadedState.outbox.count)
                } else {
                    self.syncStatus = .localOnly
                }
            } else {
                // Default production fresh install or signed-out launch: never auto-seed demo data.
                let launchNow = initialNow ?? Date()
                var blank = SampleSeedData.makeBlankState(referenceDate: launchNow)
                if let existing = try? storage.load() {
                    blank.preferredUnit = existing.preferredUnit
                    blank.colorMode = existing.colorMode
                }
                loadedState = blank
                self.accessToken = nil
                self.refreshToken = refreshToken
                self.isSignedInWithApple = false
                self.isDemoPreview = false
                self.hasCompletedHouseholdSetup = false
                self.sessionStage = .signedOut
                self.pendingJoinRequest = nil
                self.now = launchNow
                self.syncStatus = .localOnly
            }
        } else {
            if let existing = try? storage.load() {
                loadedState = existing
            } else {
                let demo = SampleSeedData.makeDemoState(referenceDate: seedReferenceDate)
                loadedState = demo
                try? storage.save(demo)
            }
            self.accessToken = nil
            self.refreshToken = nil
            self.isSignedInWithApple = loadedState.isSignedInWithApple
            self.isDemoPreview = true
            self.hasCompletedHouseholdSetup = true
            self.sessionStage = .ready
            self.pendingJoinRequest = nil
            self.now = initialNow ?? seedReferenceDate
            self.syncStatus = .localOnly
        }

        self.profile = loadedState.profile
        self.household = loadedState.household
        self.currentUserId = loadedState.currentUserId
        self.events = loadedState.events
        self.activeNapStart = loadedState.activeNapStart
        self.activeNapEventId = nil
        self.activeNursing = loadedState.activeNursingSession
        self.activePump = loadedState.activePumpSession
        self.scannedSheets = loadedState.pendingScans
        self.outbox = loadedState.outbox
        self.serverWatermark = loadedState.serverWatermark
        self.preferredUnit = loadedState.preferredUnit
        self.colorModePreference = loadedState.colorMode
        self.pumpNotificationSettings = loadedState.pumpNotificationSettings
        self.pumpNotificationAuthStatus = .notDetermined
        self.authEmail = loadedState.authEmail
        self.displayName = loadedState.displayName

        if self.usesLiveWallClock && !self.isDemoPreview {
            self.clockOffset = 0
        } else {
            self.clockOffset = self.now.timeIntervalSince(Date())
        }

        reconcileActiveTimersFromEvents()

        if autoStartClock {
            startClock()
        }
    }

    /// Creates an in-memory store seeded with realistic demo state for SwiftUI Previews and tests.
    public static func makeDemo(
        referenceDate: Date = SampleSeedData.defaultReferenceDate,
        apiClient: (any BackendAPIProviding)? = nil,
        tokenStore: any AuthTokenStorage = InMemoryAuthTokenStorage(),
        accessToken: String? = nil,
        refreshToken: String? = nil,
        notificationScheduler: any PumpNotificationScheduling = NoopPumpNotificationScheduler()
    ) -> BlythesLifeStore {
        let seed = SampleSeedData.makeDemoState(referenceDate: referenceDate)
        let memory = InMemoryLocalStateStorage(initialState: seed)
        return BlythesLifeStore(
            storage: memory,
            apiClient: apiClient,
            tokenStore: tokenStore,
            accessToken: accessToken,
            refreshToken: refreshToken,
            seedReferenceDate: referenceDate,
            initialNow: referenceDate,
            autoStartClock: false,
            notificationScheduler: notificationScheduler
        )
    }

    // MARK: - Clock Lifecycle

    public var isClockRunning: Bool {
        clockTask != nil
    }

    public var isRealtimeSyncActive: Bool {
        sseTask != nil
    }

    public func tick(now: Date) {
        self.now = now
        self.clockOffset = now.timeIntervalSince(Date())
    }

    private func refreshWallClockIfLive() {
        guard usesLiveWallClock && !isDemoPreview else { return }
        self.now = Date()
        self.clockOffset = 0
    }

    public func startClock(intervalSeconds: TimeInterval = 1.0) {
        stopClock()
        let nanos = UInt64(max(0.1, intervalSeconds) * 1_000_000_000)
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: nanos)
                if Task.isCancelled { break }
                guard let self else { break }
                if self.usesLiveWallClock && !self.isDemoPreview {
                    self.now = Date()
                } else {
                    self.now = Date().addingTimeInterval(self.clockOffset)
                }
            }
        }
    }

    public func stopClock() {
        clockTask?.cancel()
        clockTask = nil
    }

    // MARK: - Calendar & Formatting Helpers

    public var profileTimeZone: TimeZone {
        TimeZone(identifier: profile.defaultTimezone) ?? .current
    }

    public var profileCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = profileTimeZone
        return calendar
    }

    public var headerDateTitle: String {
        FormattingHelpers.formatHeaderDate(now, timeZone: profileTimeZone)
    }

    public var profileAgeLabel: String {
        FormattingHelpers.formatAge(birthDate: profile.birthDate, asOf: now, timeZone: profileTimeZone)
    }

    public var formattedInviteCode: String {
        FormattingHelpers.formatInviteCode(household.inviteCode)
    }

    public var activeEvents: [EventDTO] {
        events.filter { $0.deletedAt == nil }
    }

    /// Chronological display timestamp for Today timeline sorting & clock label.
    /// Overnight night sleep that started yesterday uses its morning wake `endedAt`.
    public func displayTimestamp(for event: EventDTO) -> Date {
        if case .sleep(let meta) = event.metadata,
           meta.sleepType == .night,
           let endedAt = event.endedAt,
           !profileCalendar.isDate(event.startedAt, inSameDayAs: endedAt)
        {
            return endedAt
        }
        return event.startedAt
    }

    /// 1-indexed daytime nap number for a nap event on its local calendar day.
    public func napNumber(for event: EventDTO) -> Int? {
        guard case .sleep(let meta) = event.metadata, meta.sleepType == .nap else {
            return nil
        }
        let calendar = profileCalendar
        let sameDayNaps = activeEvents
            .filter { candidate in
                guard case .sleep(let cMeta) = candidate.metadata, cMeta.sleepType == .nap else {
                    return false
                }
                guard candidate.endedAt != nil || candidate.id == event.id else {
                    return false
                }
                return calendar.isDate(candidate.startedAt, inSameDayAs: event.startedAt)
            }
            .sorted { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.createdAt < rhs.createdAt
            }
        guard let index = sameDayNaps.firstIndex(where: { $0.id == event.id }) else {
            return nil
        }
        return index + 1
    }

    public func eventTitle(for event: EventDTO) -> String {
        FormattingHelpers.eventTitle(event, napNumber: napNumber(for: event))
    }

    public func eventDetail(for event: EventDTO) -> String {
        FormattingHelpers.eventDetail(event, preferredUnit: preferredUnit, timeZone: profileTimeZone)
    }

    // MARK: - Today Computed Views

    /// Non-deleted completed events belonging to today's local calendar day, sorted newest first.
    /// Open-ended live timers (`isOpenLiveTimer`) are represented by live timer cards/banners until completed.
    public var todayEvents: [EventDTO] {
        events(onDayOf: now)
    }

    public var completedNapsToday: [EventDTO] {
        let calendar = profileCalendar
        return activeEvents
            .filter { event in
                guard event.eventType == .sleep,
                      case .sleep(let meta) = event.metadata,
                      meta.sleepType == .nap,
                      let endedAt = event.endedAt,
                      endedAt >= event.startedAt
                else {
                    return false
                }
                return calendar.isDate(event.startedAt, inSameDayAs: now)
            }
            .sorted { $0.startedAt < $1.startedAt }
    }

    /// Latest completed `.night` sleep `endedAt` on today's local calendar day, or `nil` if no night sleep ended today.
    public var morningWakeToday: Date? {
        let calendar = profileCalendar
        return activeEvents
            .compactMap { event -> Date? in
                guard event.eventType == .sleep,
                      case .sleep(let meta) = event.metadata,
                      meta.sleepType == .night,
                      let endedAt = event.endedAt,
                      endedAt >= event.startedAt,
                      calendar.isDate(endedAt, inSameDayAs: now)
                else {
                    return nil
                }
                return endedAt
            }
            .max()
    }

    public func classifySleep(start: Date, end: Date? = nil) -> SleepType {
        let calendar = profileCalendar
        let completedNapsForDay: [EventDTO]
        if calendar.isDate(start, inSameDayAs: now) {
            completedNapsForDay = completedNapsToday
        } else {
            completedNapsForDay = activeEvents
                .filter { event in
                    guard event.eventType == .sleep,
                          case .sleep(let meta) = event.metadata,
                          meta.sleepType == .nap,
                          let endedAt = event.endedAt,
                          endedAt >= event.startedAt
                    else {
                        return false
                    }
                    return calendar.isDate(event.startedAt, inSameDayAs: start)
                }
                .sorted { $0.startedAt < $1.startedAt }
        }
        let lastWakeAt = activeEvents
            .compactMap { event -> Date? in
                guard event.eventType == .sleep,
                      let endedAt = event.endedAt,
                      endedAt >= event.startedAt,
                      endedAt < start,
                      calendar.isDate(endedAt, inSameDayAs: start)
                else {
                    return nil
                }
                return endedAt
            }
            .max()
        return SleepClassifier.classify(
            start: start,
            end: end,
            completedNapsToday: completedNapsForDay,
            lastWakeAt: lastWakeAt,
            config: profile.scheduleConfig,
            calendar: calendar
        )
    }

    public func shouldClassifySleepAsNight(asOf referenceDate: Date) -> Bool {
        classifySleep(start: referenceDate, end: nil) == .night
    }

    public func classifyMealSlot(for date: Date, excludingEventId: UUID? = nil) -> MealSlot {
        let calendar = profileCalendar
        let existingMeals = activeEvents.filter { event in
            guard event.eventType == .meal,
                  event.id != excludingEventId,
                  calendar.isDate(event.startedAt, inSameDayAs: date)
            else {
                return false
            }
            return true
        }
        return MealSlotClassifier.classify(
            date: date,
            morningWakeAt: morningWakeToday,
            existingMealsToday: existingMeals,
            calendar: calendar
        )
    }

    public var isActiveSleepNight: Bool {
        if let activeId = activeNapEventId,
           let open = events.first(where: { $0.id == activeId && $0.deletedAt == nil && $0.endedAt == nil }),
           case .sleep(let meta) = open.metadata
        {
            return meta.sleepType == .night
        }
        if let open = latestOpenSleepEvent(), case .sleep(let meta) = open.metadata {
            return meta.sleepType == .night
        }
        if let napStart = activeNapStart {
            return shouldClassifySleepAsNight(asOf: napStart)
        }
        return false
    }

    public var isActiveNap: Bool {
        activeNapStart != nil && !isActiveSleepNight
    }

    public var shouldSuggestSwitchActiveSleepToNight: Bool {
        guard let napStart = activeNapStart, !isActiveSleepNight else {
            return false
        }
        return SleepClassifier.shouldSuggestSwitchToNight(
            startedAt: napStart,
            asOf: now,
            sleepType: .nap,
            config: profile.scheduleConfig,
            calendar: profileCalendar
        )
    }

    public var napCardState: NapCardViewModel {
        let tz = profileTimeZone
        let calendar = profileCalendar
        let completedNaps = completedNapsToday
        let napsDone = completedNaps.count

        // 1. Active live sleep timer
        if let napStart = activeNapStart {
            let elapsedMinutes = max(0, now.timeIntervalSince(napStart) / 60.0)
            let startClock = FormattingHelpers.formatClock(napStart, timeZone: tz)

            if isActiveSleepNight {
                return NapCardViewModel(
                    mode: .asleep,
                    label: "Night sleep · since \(startClock)",
                    elapsedText: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
                    progress: min(1.0, elapsedMinutes / 660.0),
                    isOver: false,
                    captionPrefix: "Night sleep",
                    highlightedClockTime: nil,
                    captionSuffix: nil,
                    primaryActionLabel: "Wake up",
                    secondaryActionLabel: "Change start time",
                    prediction: nil
                )
            }

            let capMinutes = Double(max(1, profile.scheduleConfig.napCapMinutes))
            let remaining = capMinutes - elapsedMinutes
            let capClock = FormattingHelpers.formatClock(
                napStart.addingTimeInterval(capMinutes * 60.0),
                timeZone: tz
            )
            let suffix = remaining < 0
                ? " · \(FormattingHelpers.formatDuration(minutes: -remaining)) over"
                : " · \(FormattingHelpers.formatDuration(minutes: remaining)) left"
            let sleepLabelPrefix = napsDone < profile.scheduleConfig.wakeWindowsMinutes.count
                ? "Nap \(napsDone + 1)"
                : "Sleep"

            return NapCardViewModel(
                mode: .asleep,
                label: "\(sleepLabelPrefix) · since \(startClock)",
                elapsedText: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
                progress: elapsedMinutes / capMinutes,
                isOver: remaining < 0,
                captionPrefix: "Nap cap ",
                highlightedClockTime: capClock,
                captionSuffix: suffix,
                primaryActionLabel: "Wake up",
                secondaryActionLabel: "Change start time",
                prediction: nil
            )
        }

        // Determine morning wake time and latest completed sleep end today.
        let todaySleepEnds = todayEvents.compactMap { event -> Date? in
            guard event.eventType == .sleep else { return nil }
            return event.endedAt
        }
        guard let lastWake = todaySleepEnds.max() else {
            let isBedtimeWindow = shouldClassifySleepAsNight(asOf: now)
            return NapCardViewModel(
                mode: .awake,
                label: "Awake",
                elapsedText: "—",
                progress: 0,
                isOver: false,
                captionPrefix: isBedtimeWindow ? "Bedtime window" : "No sleep logged yet today",
                highlightedClockTime: nil,
                captionSuffix: nil,
                primaryActionLabel: isBedtimeWindow ? "Start night sleep" : "Start nap",
                secondaryActionLabel: "Add a past sleep",
                prediction: nil
            )
        }

        let morningWake = morningWakeToday ?? lastWake

        let prediction = WakeWindowCalculator.predictNextNap(
            asOf: now,
            wakeUpTime: morningWake,
            completedNapsToday: completedNaps,
            config: profile.scheduleConfig,
            calendar: calendar
        )

        let elapsedMinutes = max(0, now.timeIntervalSince(lastWake) / 60.0)
        let awakeLabel = "Awake · since \(FormattingHelpers.formatClock(lastWake, timeZone: tz))"

        if let prediction {
            let targetMinutes = Double(max(1, prediction.wakeWindowMinutes))
            let remaining = prediction.recommendedStart.timeIntervalSince(now) / 60.0
            let name = prediction.isBackupCatnap ? "Backup catnap" : "Nap \(napsDone + 1)"
            let targetClock = FormattingHelpers.formatClock(prediction.recommendedStart, timeZone: tz)
            let suffix = remaining < 0
                ? " · \(FormattingHelpers.formatDuration(minutes: -remaining)) ago"
                : " · in \(FormattingHelpers.formatDuration(minutes: remaining))"

            return NapCardViewModel(
                mode: .awake,
                label: awakeLabel,
                elapsedText: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
                progress: elapsedMinutes / targetMinutes,
                isOver: remaining < 0,
                captionPrefix: "\(name) sweet spot ",
                highlightedClockTime: targetClock,
                captionSuffix: suffix,
                primaryActionLabel: "Start nap",
                secondaryActionLabel: "Add a past sleep",
                prediction: prediction
            )
        }

        // All daytime naps complete (or past backup catnap cutoff / inside evening bedtime window) -> Bedtime sweet spot
        let bedtimeMinutes = Double(max(60, profile.scheduleConfig.bedtimeWakeWindowMinutes))
        let rawBedtime = lastWake.addingTimeInterval(bedtimeMinutes * 60.0)
        let targetBedtime = makeTimeOfDay(
            onDayOf: now,
            minutesFromMidnight: profile.scheduleConfig.targetBedtimeMinutesFromMidnight,
            calendar: calendar
        )
        let bedtimeTarget: Date
        if now >= targetBedtime.addingTimeInterval(-90 * 60),
           rawBedtime > targetBedtime.addingTimeInterval(45 * 60)
        {
            bedtimeTarget = targetBedtime
        } else {
            bedtimeTarget = rawBedtime
        }
        let effectiveBedtimeWindowMinutes = max(1.0, bedtimeTarget.timeIntervalSince(lastWake) / 60.0)
        let remaining = bedtimeTarget.timeIntervalSince(now) / 60.0
        let bedtimeClock = FormattingHelpers.formatClock(bedtimeTarget, timeZone: tz)
        let suffix = remaining < 0
            ? " · \(FormattingHelpers.formatDuration(minutes: -remaining)) ago"
            : " · in \(FormattingHelpers.formatDuration(minutes: remaining))"

        return NapCardViewModel(
            mode: .awake,
            label: awakeLabel,
            elapsedText: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
            progress: elapsedMinutes / effectiveBedtimeWindowMinutes,
            isOver: remaining < 0,
            captionPrefix: "Bedtime sweet spot ",
            highlightedClockTime: bedtimeClock,
            captionSuffix: suffix,
            primaryActionLabel: "Start night sleep",
            secondaryActionLabel: "Add a past sleep",
            prediction: nil
        )
    }

    public var lastFeedGlance: GlanceSummary {
        guard let feed = todayEvents.first(where: { $0.eventType == .feeding }) else {
            return GlanceSummary(title: "Last feed", elapsedText: "—", subtitle: "None today", isNursing: false, event: nil)
        }
        let isNursing: Bool
        if case .feeding(let meta) = feed.metadata {
            isNursing = meta.method == .breast
        } else {
            isNursing = false
        }
        let elapsedMinutes = max(0, now.timeIntervalSince(feed.startedAt) / 60.0)
        let detail = eventDetail(for: feed)
        return GlanceSummary(
            title: "Last feed",
            elapsedText: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
            subtitle: isNursing ? "Nursed \(detail)" : detail,
            isNursing: isNursing,
            event: feed
        )
    }

    /// Most recent completed nursing session's ending side (`.left` or `.right`) across all history so overnight feeds remember yesterday's last side.
    public var lastNursingSideInfo: LastNursingSideInfo? {
        let latestNursing = activeEvents
            .filter { event in
                guard !event.isOpenLiveTimer,
                      event.eventType == .feeding,
                      case .feeding(let meta) = event.metadata,
                      meta.method == .breast
                else {
                    return false
                }
                return true
            }
            .sorted { lhs, rhs in
                let lt = lhs.endedAt ?? lhs.startedAt
                let rt = rhs.endedAt ?? rhs.startedAt
                if lt != rt { return lt > rt }
                return lhs.createdAt > rhs.createdAt
            }
            .first

        guard let latestNursing, case .feeding(let meta) = latestNursing.metadata else {
            return nil
        }

        let explicitLast: BreastSide? = (meta.lastSide == .left || meta.lastSide == .right) ? meta.lastSide : nil
        let fallbackSide: BreastSide? = (meta.side == .left || meta.side == .right) ? meta.side : nil
        guard let resolvedSide = explicitLast ?? fallbackSide else {
            return nil
        }
        return LastNursingSideInfo(side: resolvedSide, at: latestNursing.endedAt ?? latestNursing.startedAt)
    }

    public var feedSweetSpot: RhythmSweetSpotViewModel {
        let tz = profileTimeZone
        let glance = lastFeedGlance
        let isNight = isActiveSleepNight
        let prediction = FeedPredictor.predictNextFeed(
            asOf: now,
            wakeUpTime: morningWakeToday,
            eventsToday: todayEvents,
            isNightSleepActive: isNight,
            config: profile.scheduleConfig,
            calendar: profileCalendar
        )

        if let prediction {
            if prediction.isLightFeedNote {
                return RhythmSweetSpotViewModel(
                    title: "Last feed",
                    primaryValue: glance.elapsedText,
                    subtitle: glance.subtitle,
                    progress: nil,
                    isOver: false,
                    sweetSpotPrefix: "Light feed · may want more soon",
                    highlightedClockTime: nil,
                    sweetSpotSuffix: nil,
                    isNursing: glance.isNursing,
                    suggestedMealSlot: nil
                )
            }

            let targetClock = FormattingHelpers.formatClock(prediction.recommendedStart, timeZone: tz)
            let remaining = prediction.recommendedStart.timeIntervalSince(now) / 60.0
            let suffix = remaining < 0
                ? " · \(FormattingHelpers.formatDuration(minutes: -remaining)) ago"
                : " · in \(FormattingHelpers.formatDuration(minutes: remaining))"

            if prediction.isBedtimeFeed {
                let progress: Double? = prediction.lastFeedAt.map { lastFeedAt in
                    let spanMinutes = max(1.0, prediction.recommendedStart.timeIntervalSince(lastFeedAt) / 60.0)
                    return max(0, now.timeIntervalSince(lastFeedAt) / 60.0) / spanMinutes
                }
                return RhythmSweetSpotViewModel(
                    title: "Last feed",
                    primaryValue: glance.elapsedText,
                    subtitle: glance.subtitle,
                    progress: progress,
                    isOver: remaining < 0,
                    sweetSpotPrefix: "Bedtime feed ",
                    highlightedClockTime: targetClock,
                    sweetSpotSuffix: suffix,
                    isNursing: glance.isNursing,
                    suggestedMealSlot: nil
                )
            }

            let progress: Double? = prediction.lastFeedAt.map { lastFeedAt in
                max(0, now.timeIntervalSince(lastFeedAt) / 60.0) / Double(max(1, prediction.intervalMinutes))
            }

            return RhythmSweetSpotViewModel(
                title: "Last feed",
                primaryValue: glance.elapsedText,
                subtitle: glance.subtitle,
                progress: progress,
                isOver: remaining < 0,
                sweetSpotPrefix: "Next ",
                highlightedClockTime: targetClock,
                sweetSpotSuffix: suffix,
                isNursing: glance.isNursing,
                suggestedMealSlot: nil
            )
        }

        let captionPrefix: String?
        if isNight {
            captionPrefix = "Night sleep"
        } else if glance.event != nil {
            captionPrefix = "Done for tonight"
        } else {
            captionPrefix = nil
        }

        return RhythmSweetSpotViewModel(
            title: "Last feed",
            primaryValue: glance.elapsedText,
            subtitle: glance.subtitle,
            progress: nil,
            isOver: false,
            sweetSpotPrefix: captionPrefix,
            highlightedClockTime: nil,
            sweetSpotSuffix: nil,
            isNursing: glance.isNursing,
            suggestedMealSlot: nil
        )
    }

    public var mealSweetSpot: RhythmSweetSpotViewModel {
        let tz = profileTimeZone
        let isNight = isActiveSleepNight
        let lastMeal = todayEvents.first(where: { $0.eventType == .meal })
        let prediction = MealPredictor.predictNextMeal(
            asOf: now,
            eventsToday: todayEvents,
            isNightSleepActive: isNight,
            isNapActive: isActiveNap,
            config: profile.scheduleConfig,
            calendar: profileCalendar
        )

        if let prediction {
            let slotName = mealSlotTitle(prediction.slot)
            let subtitle: String = {
                guard let lastMeal else { return "None logged today" }
                let lastClock = FormattingHelpers.formatClock(lastMeal.startedAt, timeZone: tz)
                return "Last: \(eventTitle(for: lastMeal)) · \(lastClock)"
            }()

            if prediction.isWaitingForNap {
                return RhythmSweetSpotViewModel(
                    title: "Next meal",
                    primaryValue: slotName,
                    subtitle: subtitle,
                    progress: nil,
                    isOver: false,
                    sweetSpotPrefix: "Waiting until after nap",
                    highlightedClockTime: nil,
                    sweetSpotSuffix: nil,
                    isNursing: false,
                    suggestedMealSlot: prediction.slot
                )
            }

            let targetClock = FormattingHelpers.formatClock(prediction.recommendedStart, timeZone: tz)
            let remaining = prediction.recommendedStart.timeIntervalSince(now) / 60.0
            let isOver = remaining < 0
            let progress = max(0, min(1.2, 1.0 - (remaining / 180.0)))
            let suffix = isOver
                ? " · \(FormattingHelpers.formatDuration(minutes: -remaining)) ago"
                : " · in \(FormattingHelpers.formatDuration(minutes: remaining))"

            return RhythmSweetSpotViewModel(
                title: "Next meal",
                primaryValue: slotName,
                subtitle: subtitle,
                progress: progress,
                isOver: isOver,
                sweetSpotPrefix: prediction.isSpacedAfterFeed ? "After feed · " : "Around ",
                highlightedClockTime: targetClock,
                sweetSpotSuffix: suffix,
                isNursing: false,
                suggestedMealSlot: prediction.slot
            )
        }

        if let lastMeal {
            let elapsedMinutes = max(0, now.timeIntervalSince(lastMeal.startedAt) / 60.0)
            let mealTitle = eventTitle(for: lastMeal)
            let detail = eventDetail(for: lastMeal)
            let subtitle = detail == "Logged"
                ? "\(mealTitle) · \(FormattingHelpers.formatClock(lastMeal.startedAt, timeZone: tz))"
                : "\(mealTitle) · \(detail)"

            return RhythmSweetSpotViewModel(
                title: "Last meal",
                primaryValue: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
                subtitle: subtitle,
                progress: nil,
                isOver: false,
                sweetSpotPrefix: isNight ? "Night sleep" : "Done for today",
                highlightedClockTime: nil,
                sweetSpotSuffix: nil,
                isNursing: false,
                suggestedMealSlot: nil
            )
        }

        return RhythmSweetSpotViewModel(
            title: "Meals",
            primaryValue: "—",
            subtitle: "None logged today",
            progress: nil,
            isOver: false,
            sweetSpotPrefix: isNight ? "Night sleep" : nil,
            highlightedClockTime: nil,
            sweetSpotSuffix: nil,
            isNursing: false,
            suggestedMealSlot: nil
        )
    }

    private func mealSlotTitle(_ slot: MealSlot) -> String {
        FormattingHelpers.formatMealSlot(slot)
    }

    public var lastDiaperGlance: GlanceSummary {
        guard let diaper = todayEvents.first(where: { $0.eventType == .diaper }) else {
            return GlanceSummary(title: "Last diaper", elapsedText: "—", subtitle: "None today", isNursing: false, event: nil)
        }
        let elapsedMinutes = max(0, now.timeIntervalSince(diaper.startedAt) / 60.0)
        return GlanceSummary(
            title: "Last diaper",
            elapsedText: FormattingHelpers.formatDuration(minutes: elapsedMinutes),
            subtitle: eventDetail(for: diaper),
            isNursing: false,
            event: diaper
        )
    }

    public var pendingReviewSheet: ScannedSheetRecord? {
        scannedSheets.first(where: { $0.status == .pendingReview })
    }

    public var pendingReviewCount: Int {
        scannedSheets.filter { $0.status == .pendingReview }.count
    }

    // MARK: - 7-Day Rhythm Aggregation

    public func rhythmWeekDays(endingOn anchorDate: Date) -> [RhythmDaySummary] {
        let calendar = profileCalendar
        let tz = profileTimeZone
        let anchorDayStart = calendar.startOfDay(for: anchorDate)
        let todayStart = calendar.startOfDay(for: now)
        let weekStart = calendar.date(byAdding: .day, value: -6, to: anchorDayStart) ?? anchorDayStart
        let weekEnd = calendar.date(byAdding: .day, value: 1, to: anchorDayStart) ?? anchorDayStart
        let searchFloor = weekStart.addingTimeInterval(-36 * 3600)

        let weekCandidates = events.filter { event in
            event.deletedAt == nil
                && !event.isOpenLiveTimer
                && event.startedAt < weekEnd
                && (event.endedAt ?? event.startedAt) >= searchFloor
        }

        let weekdayFormatter = DateFormatter()
        weekdayFormatter.locale = Locale(identifier: "en_US_POSIX")
        weekdayFormatter.calendar = calendar
        weekdayFormatter.timeZone = tz
        weekdayFormatter.dateFormat = "EEE"

        let headerFormatter = DateFormatter()
        headerFormatter.locale = Locale(identifier: "en_US_POSIX")
        headerFormatter.calendar = calendar
        headerFormatter.timeZone = tz
        headerFormatter.dateFormat = "EEE, MMM d"

        let isoFormatter = DateFormatter()
        isoFormatter.locale = Locale(identifier: "en_US_POSIX")
        isoFormatter.calendar = calendar
        isoFormatter.timeZone = tz
        isoFormatter.dateFormat = "yyyy-MM-dd"

        var summaries: [RhythmDaySummary] = []
        summaries.reserveCapacity(7)

        for offset in -6 ... 0 {
            guard let dayStart = calendar.date(byAdding: .day, value: offset, to: anchorDayStart),
                  let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)
            else {
                continue
            }
            let isToday = calendar.isDate(dayStart, inSameDayAs: todayStart)

            var sleepSpans: [RhythmSleepSpan] = []
            var bottleMarks: [RhythmBottleMark] = []
            var nursingSpans: [RhythmNursingSpan] = []
            var pumpMarks: [RhythmPumpMark] = []
            var mealMinutes: [Double] = []
            var diaperMinutes: [Double] = []

            for event in weekCandidates {
                switch event.metadata {
                case .sleep(let meta):
                    // Open-ended active sleep events are rendered once via `activeNapStart` below so they are never double-counted.
                    guard let effectiveEnd = event.endedAt else { continue }
                    guard effectiveEnd > dayStart && event.startedAt < dayEnd else { continue }
                    let clippedStart = max(event.startedAt, dayStart)
                    let clippedEnd = min(effectiveEnd, dayEnd)
                    let startMin = clippedStart.timeIntervalSince(dayStart) / 60.0
                    let endMin = clippedEnd.timeIntervalSince(dayStart) / 60.0
                    if endMin > startMin {
                        sleepSpans.append(
                            RhythmSleepSpan(
                                id: "\(event.id.uuidString)-\(offset)",
                                startMinute: startMin,
                                endMinute: endMin,
                                isLive: false,
                                isNap: meta.sleepType == .nap
                            )
                        )
                    }

                case .feeding(let meta):
                    if meta.method == .breast {
                        let explicitDuration: Double? = {
                            if let durationMinutes = meta.durationMinutes, durationMinutes > 0 {
                                return durationMinutes
                            }
                            let sideSeconds = (meta.leftDurationSeconds ?? 0) + (meta.rightDurationSeconds ?? 0)
                            if sideSeconds > 0 {
                                return max(1, Double(sideSeconds) / 60.0)
                            }
                            return nil
                        }()

                        let wallDuration: Double? = event.endedAt.flatMap { endedAt in
                            let mins = endedAt.timeIntervalSince(event.startedAt) / 60.0
                            return mins > 0 ? mins : nil
                        }

                        let resolvedDuration = explicitDuration ?? wallDuration ?? 1.0
                        let effectiveEnd: Date = {
                            if let endedAt = event.endedAt, endedAt > event.startedAt {
                                return endedAt
                            }
                            return event.startedAt.addingTimeInterval(max(1.0, resolvedDuration) * 60.0)
                        }()

                        guard effectiveEnd > dayStart && event.startedAt < dayEnd else { continue }
                        let clippedStart = max(event.startedAt, dayStart)
                        let clippedEnd = min(effectiveEnd, dayEnd)
                        let startMin = clippedStart.timeIntervalSince(dayStart) / 60.0
                        let clippedDuration = clippedEnd.timeIntervalSince(clippedStart) / 60.0
                        guard clippedDuration > 0 else { continue }

                        let spanDuration: Double
                        if event.startedAt >= dayStart && effectiveEnd <= dayEnd {
                            spanDuration = explicitDuration ?? max(1.0, clippedDuration)
                        } else {
                            spanDuration = clippedDuration
                        }

                        nursingSpans.append(
                            RhythmNursingSpan(
                                id: "\(event.id.uuidString)-\(offset)",
                                startMinute: startMin,
                                durationMinutes: spanDuration,
                                isLive: false
                            )
                        )
                    } else {
                        guard event.startedAt >= dayStart && event.startedAt < dayEnd else { continue }
                        let minute = event.startedAt.timeIntervalSince(dayStart) / 60.0
                        let ml = meta.amountMl ?? 0
                        let oz = UnitConversion.mlToOz(ml)
                        bottleMarks.append(
                            RhythmBottleMark(
                                id: event.id.uuidString,
                                minute: minute,
                                amountOz: oz,
                                amountMl: ml,
                                substance: meta.substance
                            )
                        )
                    }

                case .pump(let meta):
                    guard event.startedAt >= dayStart && event.startedAt < dayEnd else { continue }
                    let minute = event.startedAt.timeIntervalSince(dayStart) / 60.0
                    let ml = meta.amountMl ?? ((meta.leftAmountMl ?? 0) + (meta.rightAmountMl ?? 0))
                    let oz = UnitConversion.mlToOz(ml)
                    pumpMarks.append(
                        RhythmPumpMark(
                            id: event.id.uuidString,
                            minute: minute,
                            amountOz: oz,
                            amountMl: ml,
                            durationMinutes: meta.durationMinutes,
                            isLive: false
                        )
                    )

                case .meal:
                    guard event.startedAt >= dayStart && event.startedAt < dayEnd else { continue }
                    mealMinutes.append(event.startedAt.timeIntervalSince(dayStart) / 60.0)

                case .diaper:
                    guard event.startedAt >= dayStart && event.startedAt < dayEnd else { continue }
                    diaperMinutes.append(event.startedAt.timeIntervalSince(dayStart) / 60.0)

                case .bath, .medicine, .note:
                    break
                }
            }

            // Include live active nap span on today's column
            if isToday, let napStart = activeNapStart, now >= napStart {
                let openSleepIsNap = !isActiveSleepNight
                let clippedStart = max(napStart, dayStart)
                let clippedEnd = min(now, dayEnd)
                let startMin = clippedStart.timeIntervalSince(dayStart) / 60.0
                let endMin = clippedEnd.timeIntervalSince(dayStart) / 60.0
                if endMin >= startMin {
                    sleepSpans.append(
                        RhythmSleepSpan(
                            id: "live-nap",
                            startMinute: startMin,
                            endMinute: endMin,
                            isLive: true,
                            isNap: openSleepIsNap
                        )
                    )
                }
            }

            // Include live active nursing span on today's column
            if isToday, let nursing = activeNursing, now >= nursing.startedAt {
                let clippedStart = max(nursing.startedAt, dayStart)
                let startMin = min(1440.0, max(0.0, clippedStart.timeIntervalSince(dayStart) / 60.0))
                let elapsed = nursing.elapsedSeconds(asOf: now)
                let liveDuration = max(1.0, elapsed.total / 60.0)
                let clampedDuration = min(liveDuration, max(0.0, 1440.0 - startMin))
                if clampedDuration > 0 {
                    nursingSpans.append(
                        RhythmNursingSpan(
                            id: "live-nursing",
                            startMinute: startMin,
                            durationMinutes: clampedDuration,
                            isLive: true
                        )
                    )
                }
            }

            // Include live active pump mark on today's column
            if isToday, let pump = activePump, now >= pump.startedAt {
                let clippedStart = max(pump.startedAt, dayStart)
                let minute = min(1440.0, max(0.0, clippedStart.timeIntervalSince(dayStart) / 60.0))
                let elapsed = pump.elapsedSeconds(asOf: now)
                let liveDuration = max(1.0, elapsed.session / 60.0)
                pumpMarks.append(
                    RhythmPumpMark(
                        id: "live-pump",
                        minute: minute,
                        amountOz: 0,
                        amountMl: 0,
                        durationMinutes: liveDuration,
                        isLive: true
                    )
                )
            }

            sleepSpans.sort { $0.startMinute < $1.startMinute }
            bottleMarks.sort { $0.minute < $1.minute }
            nursingSpans.sort { $0.startMinute < $1.startMinute }
            pumpMarks.sort { $0.minute < $1.minute }
            mealMinutes.sort()
            diaperMinutes.sort()

            let weekdayShort = weekdayFormatter.string(from: dayStart)
            let initial = weekdayShort.first.map(String.init) ?? ""
            let dayNum = calendar.component(.day, from: dayStart)

            summaries.append(
                RhythmDaySummary(
                    id: isoFormatter.string(from: dayStart),
                    date: dayStart,
                    weekdayShort: weekdayShort,
                    weekdayInitial: initial,
                    dayNumber: dayNum,
                    headerLabel: headerFormatter.string(from: dayStart),
                    isToday: isToday,
                    sleepSpans: sleepSpans,
                    bottleMarks: bottleMarks,
                    nursingSpans: nursingSpans,
                    pumpMarks: pumpMarks,
                    mealMinutes: mealMinutes,
                    diaperMinutes: diaperMinutes
                )
            )
        }

        return summaries
    }

    public var rhythmWeekDays: [RhythmDaySummary] {
        rhythmWeekDays(endingOn: now)
    }

    public func rhythmWeekRangeTitle(for days: [RhythmDaySummary]) -> String {
        guard let first = days.first, let last = days.last else { return "" }
        return FormattingHelpers.formatWeekRange(
            start: first.date,
            end: last.date,
            timeZone: profileTimeZone,
            referenceDate: now
        )
    }

    public var rhythmWeekRangeTitle: String {
        rhythmWeekRangeTitle(for: rhythmWeekDays)
    }

    public func rhythmWeekPumpedSummary(for days: [RhythmDaySummary]) -> (oz: Double, ml: Double, count: Int) {
        let ozSum = days.reduce(0.0) { $0 + $1.totalPumpedOz }
        let mlSum = days.reduce(0.0) { $0 + $1.totalPumpedMl }
        let count = days.reduce(0) { $0 + $1.pumpCount }
        return (
            oz: (ozSum * 100.0).rounded() / 100.0,
            ml: (mlSum * 10.0).rounded() / 10.0,
            count: count
        )
    }

    public var rhythmWeekTotalPumpedOz: Double {
        rhythmWeekPumpedSummary(for: rhythmWeekDays).oz
    }

    public var rhythmWeekTotalPumpedMl: Double {
        rhythmWeekPumpedSummary(for: rhythmWeekDays).ml
    }

    public var rhythmWeekPumpCount: Int {
        rhythmWeekPumpedSummary(for: rhythmWeekDays).count
    }

    // MARK: - Rhythm Period Analytics (Week | Month | Year)

    public func rhythmPeriodSummary(
        period: RhythmPeriod,
        anchorDate: Date? = nil
    ) -> RhythmPeriodSummary {
        // Always register `@Observable` dependency on `events` even when serving from cache.
        _ = events.count
        let timeZone = profileTimeZone
        let calendar = profileCalendar
        let effectiveAnchor = anchorDate ?? now
        let bounds = RhythmPeriodAnalytics.computePeriodBounds(
            period: period,
            anchorDate: effectiveAnchor,
            now: now,
            calendar: calendar,
            timeZone: timeZone
        )

        let cacheKey = PeriodSummaryCacheKey(
            eventsVersion: eventsVersion,
            period: period,
            periodStart: bounds.periodStart,
            todayStart: bounds.todayStart,
            timeZoneIdentifier: timeZone.identifier
        )
        if let cached = periodSummaryCache[cacheKey] {
            return cached
        }

        let summary = RhythmPeriodAnalytics.summarize(
            events: events,
            period: period,
            anchorDate: effectiveAnchor,
            now: now,
            timeZone: timeZone
        )
        if periodSummaryCache.count >= Self.maxPeriodSummaryCacheEntries {
            periodSummaryCache.removeAll(keepingCapacity: true)
        }
        periodSummaryCache[cacheKey] = summary
        return summary
    }

    public func rhythmPeriodAnchorForStepping(
        _ period: RhythmPeriod,
        from currentAnchor: Date?,
        by delta: Int
    ) -> Date? {
        let calendar = profileCalendar
        let todayStart = calendar.startOfDay(for: now)

        switch period {
        case .week:
            let anchorDay = currentAnchor.map { min(calendar.startOfDay(for: $0), todayStart) } ?? todayStart
            let target = calendar.date(byAdding: .day, value: delta * 7, to: anchorDay) ?? anchorDay
            return target >= todayStart ? nil : target

        case .month:
            let currentMonthStart = RhythmPeriodAnalytics.startOfMonth(for: todayStart, calendar: calendar)
            let anchorMonthStart: Date = currentAnchor.map {
                let clampedDay = min(calendar.startOfDay(for: $0), todayStart)
                return min(RhythmPeriodAnalytics.startOfMonth(for: clampedDay, calendar: calendar), currentMonthStart)
            } ?? currentMonthStart
            let targetMonthStart = calendar.date(byAdding: .month, value: delta, to: anchorMonthStart) ?? anchorMonthStart
            return targetMonthStart >= currentMonthStart ? nil : targetMonthStart

        case .year:
            let currentYearStart = RhythmPeriodAnalytics.startOfYear(for: todayStart, calendar: calendar)
            let anchorYearStart: Date = currentAnchor.map {
                let clampedDay = min(calendar.startOfDay(for: $0), todayStart)
                return min(RhythmPeriodAnalytics.startOfYear(for: clampedDay, calendar: calendar), currentYearStart)
            } ?? currentYearStart
            let targetYearStart = calendar.date(byAdding: .year, value: delta, to: anchorYearStart) ?? anchorYearStart
            return targetYearStart >= currentYearStart ? nil : targetYearStart
        }
    }

    public var earliestEventDate: Date? {
        var earliest: Date?
        for event in events where event.deletedAt == nil && !event.isOpenLiveTimer {
            if let current = earliest {
                if event.startedAt < current {
                    earliest = event.startedAt
                }
            } else {
                earliest = event.startedAt
            }
        }
        return earliest
    }

    public func events(onDayOf date: Date) -> [EventDTO] {
        let calendar = profileCalendar
        let dayStart = calendar.startOfDay(for: date)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)
            ?? dayStart.addingTimeInterval(24 * 3600)

        var matched: [EventDTO] = []
        for event in events where event.deletedAt == nil && !event.isOpenLiveTimer {
            if event.startedAt >= dayStart && event.startedAt < dayEnd {
                matched.append(event)
            } else if case .sleep(let meta) = event.metadata,
                      meta.sleepType == .night,
                      let endedAt = event.endedAt,
                      endedAt >= dayStart && endedAt < dayEnd
            {
                matched.append(event)
            }
        }

        return matched.sorted { lhs, rhs in
            let lt = displayTimestamp(for: lhs)
            let rt = displayTimestamp(for: rhs)
            if lt != rt { return lt > rt }
            return lhs.createdAt > rhs.createdAt
        }
    }

    // MARK: - Sleep & Nap Actions (Multi-Device Live Sync)

    /// Marks the store as having been backgrounded, pausing the live clock and realtime SSE stream
    /// so backgrounded tasks never churn SwiftUI or network sockets, and flagging a fresh pull on next live action.
    public func markAppDidEnterBackground() {
        if isLiveSession {
            needsForegroundPullBeforeLiveAction = true
        }
        stopClock()
        stopRealtimeSync()
    }

    /// Sync-safe wrapper around `toggleNap(at:)` that captures the parent's exact tap time immediately,
    /// waits briefly (bounded by 1.5s) for any pending foreground/SSE pull in live sessions, and avoids
    /// double-wake-up or duplicate-start races when a partner already toggled sleep on another device.
    @discardableResult
    public func toggleNapSyncSafe() async -> EventDTO? {
        guard !isSyncingLiveNapAction else { return nil }
        refreshWallClockIfLive()
        let tappedAt = now
        let intendedToWakeUp = (activeNapStart != nil)

        guard isLiveSession else {
            return toggleNap(at: tappedAt)
        }

        if inFlightResumeTask != nil
            || inFlightPullTask != nil
            || needsForegroundPullBeforeLiveAction
            || sseTask == nil
        {
            isSyncingLiveNapAction = true
            defer { isSyncingLiveNapAction = false }

            await waitForFreshPullBeforeLiveTimerAction(timeoutNanoseconds: 1_500_000_000)

            if intendedToWakeUp && activeNapStart == nil {
                showToast("Already marked awake", undo: nil)
                return nil
            }
            if !intendedToWakeUp && activeNapStart != nil {
                showToast("Sleep already running", undo: nil)
                return nil
            }
        }

        return toggleNap(at: tappedAt)
    }

    @discardableResult
    public func toggleNap(at overrideNow: Date? = nil) -> EventDTO? {
        if overrideNow == nil {
            refreshWallClockIfLive()
        }
        let actionNow = overrideNow ?? now
        guard let napStart = activeNapStart else {
            // Single-open-sleep invariant: close any stray older open sleep event before starting a new one.
            for idx in events.indices where events[idx].profileId == profile.id
                && events[idx].eventType == .sleep
                && events[idx].endedAt == nil
                && events[idx].deletedAt == nil
            {
                var stray = events[idx]
                stray.endedAt = max(stray.startedAt, actionNow)
                stray.updatedAt = nextMonotonicUpdatedAt(after: stray.updatedAt)
                stray.updatedBy = currentUserId
                events[idx] = stray
                enqueueEventOutbox(stray, operation: .upsert)
            }

            let isNight = shouldClassifySleepAsNight(asOf: actionNow)
            let openSleep = makeEvent(
                type: .sleep,
                startedAt: actionNow,
                endedAt: nil,
                metadata: .sleep(SleepMetadata(sleepType: isNight ? .night : .nap))
            )
            activeNapStart = actionNow
            activeNapEventId = openSleep.id
            appendEvents([openSleep])

            showToast(isNight ? "Night sleep started on every device" : "Nap timer started on every device") { [weak self] in
                guard let self else { return }
                self.activeNapStart = nil
                self.activeNapEventId = nil
                if self.hasLiveSession {
                    if let idx = self.events.firstIndex(where: { $0.id == openSleep.id }) {
                        var softDeleted = self.events[idx]
                        softDeleted.deletedAt = self.now
                        softDeleted.updatedAt = self.nextMonotonicUpdatedAt(after: softDeleted.updatedAt)
                        softDeleted.updatedBy = self.currentUserId
                        self.events[idx] = softDeleted
                        self.enqueueEventOutbox(softDeleted, operation: .delete)
                        self.persistState()
                        self.triggerBackgroundFlush()
                    }
                } else {
                    self.removeNewlyCreatedEvents(ids: [openSleep.id])
                }
            }
            return nil
        }

        let end = max(actionNow, napStart)
        let napNumber = completedNapsToday.count + 1

        if let openIndex = activeOpenSleepEventIndex() {
            let previousOpen = events[openIndex]
            let isNight: Bool = {
                if case .sleep(let meta) = previousOpen.metadata {
                    return meta.sleepType == .night
                }
                return shouldClassifySleepAsNight(asOf: napStart)
            }()

            var completed = previousOpen
            completed.startedAt = napStart
            completed.endedAt = end
            completed.updatedAt = nextMonotonicUpdatedAt(after: previousOpen.updatedAt)
            completed.updatedBy = currentUserId
            events[openIndex] = completed
            enqueueEventOutbox(completed, operation: .upsert)

            // Single-open-sleep invariant: close any other stray open sleep events so a second "Wake up" can never resurrect.
            for idx in events.indices where idx != openIndex
                && events[idx].profileId == profile.id
                && events[idx].eventType == .sleep
                && events[idx].endedAt == nil
                && events[idx].deletedAt == nil
            {
                var stray = events[idx]
                stray.endedAt = max(stray.startedAt, napStart)
                stray.updatedAt = nextMonotonicUpdatedAt(after: stray.updatedAt)
                stray.updatedBy = currentUserId
                events[idx] = stray
                enqueueEventOutbox(stray, operation: .upsert)
            }

            activeNapStart = nil
            activeNapEventId = nil
            persistState()
            triggerBackgroundFlush()

            let savedMessage = isNight ? "Night sleep saved" : "Nap \(napNumber) saved"
            showToast(savedMessage) { [weak self] in
                guard let self else { return }
                if let idx = self.events.firstIndex(where: { $0.id == completed.id }) {
                    var reopened = completed
                    reopened.endedAt = nil
                    reopened.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[idx].updatedAt)
                    reopened.updatedBy = self.currentUserId
                    self.events[idx] = reopened
                    self.enqueueEventOutbox(reopened, operation: .upsert)
                }
                self.activeNapStart = napStart
                self.activeNapEventId = completed.id
                self.persistState()
                self.triggerBackgroundFlush()
            }
            return completed
        }

        // Legacy fallback when `activeNapStart` existed without a backing open-ended event
        let isNight = shouldClassifySleepAsNight(asOf: napStart)
        let sleepEvent = makeEvent(
            type: .sleep,
            startedAt: napStart,
            endedAt: end,
            metadata: .sleep(SleepMetadata(sleepType: isNight ? .night : .nap))
        )

        activeNapStart = nil
        activeNapEventId = nil
        appendEvents([sleepEvent])

        let savedMessage = isNight ? "Night sleep saved" : "Nap \(napNumber) saved"
        showToast(savedMessage) { [weak self] in
            guard let self else { return }
            self.removeNewlyCreatedEvents(ids: [sleepEvent.id])
            self.activeNapStart = napStart
            self.activeNapEventId = nil
            self.persistState()
        }
        return sleepEvent
    }

    public func updateActiveNapStart(_ newStart: Date) {
        refreshWallClockIfLive()
        let previous = activeNapStart
        activeNapStart = newStart

        let openEventId: UUID?
        let previousOpenEvent: EventDTO?
        if let idx = activeOpenSleepEventIndex() {
            previousOpenEvent = events[idx]
            openEventId = events[idx].id
            activeNapEventId = openEventId
            var updated = events[idx]
            updated.startedAt = newStart
            updated.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
            updated.updatedBy = currentUserId
            events[idx] = updated
            enqueueEventOutbox(updated, operation: .upsert)
            triggerBackgroundFlush()
        } else {
            openEventId = nil
            previousOpenEvent = nil
        }

        persistState()
        let clock = FormattingHelpers.formatClock(newStart, timeZone: profileTimeZone)
        showToast("Nap start set to \(clock)") { [weak self] in
            guard let self else { return }
            self.activeNapStart = previous
            if let openEventId,
               let previousOpenEvent,
               let idx = self.events.firstIndex(where: { $0.id == openEventId })
            {
                var reverted = previousOpenEvent
                reverted.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[idx].updatedAt)
                reverted.updatedBy = self.currentUserId
                self.events[idx] = reverted
                self.enqueueEventOutbox(reverted, operation: .upsert)
                self.triggerBackgroundFlush()
            }
            self.persistState()
        }
    }

    public func switchActiveSleepType(_ newType: SleepType) {
        refreshWallClockIfLive()
        guard activeNapStart != nil else { return }
        guard let idx = activeOpenSleepEventIndex() else { return }

        let previous = events[idx]
        let existingLocation: SleepLocation?
        if case .sleep(let meta) = previous.metadata {
            if meta.sleepType == newType {
                return
            }
            existingLocation = meta.location
        } else {
            existingLocation = nil
        }

        var updated = previous
        updated.metadata = .sleep(SleepMetadata(sleepType: newType, location: existingLocation))
        updated.updatedAt = nextMonotonicUpdatedAt(after: previous.updatedAt)
        updated.updatedBy = currentUserId
        events[idx] = updated

        enqueueEventOutbox(updated, operation: .upsert)
        persistState()
        triggerBackgroundFlush()

        let eventId = updated.id
        let previousMetadata = previous.metadata
        let toastMessage = newType == .night ? "Switched to night sleep" : "Switched to nap"
        showToast(toastMessage) { [weak self] in
            guard let self,
                  let revertIdx = self.events.firstIndex(where: { $0.id == eventId })
            else { return }
            var reverted = self.events[revertIdx]
            reverted.metadata = previousMetadata
            reverted.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[revertIdx].updatedAt)
            reverted.updatedBy = self.currentUserId
            self.events[revertIdx] = reverted
            self.enqueueEventOutbox(reverted, operation: .upsert)
            self.persistState()
            self.triggerBackgroundFlush()
        }
    }

    @discardableResult
    public func logPastSleep(
        isNap: Bool,
        start: Date,
        end: Date,
        location: SleepLocation? = nil,
        notes: String? = nil
    ) -> EventDTO? {
        refreshWallClockIfLive()
        guard end > start else { return nil }
        let event = makeEvent(
            type: .sleep,
            startedAt: start,
            endedAt: end,
            notes: trimmedNonEmpty(notes),
            metadata: .sleep(SleepMetadata(sleepType: isNap ? .nap : .night, location: location))
        )
        let duration = FormattingHelpers.formatDuration(minutes: end.timeIntervalSince(start) / 60.0)
        commitNewEvents([event], toastMessage: "\(isNap ? "Nap" : "Night sleep") logged · \(duration)")
        return event
    }

    // MARK: - Nursing Actions (Multi-Device Live Sync)

    public func tapNursingSide(_ side: BreastSide) {
        refreshWallClockIfLive()
        let targetSide: BreastSide = (side == .right) ? .right : .left
        guard let session = activeNursing else {
            let openEvent = makeEvent(
                type: .feeding,
                startedAt: now,
                endedAt: nil,
                metadata: .feeding(
                    FeedingMetadata(
                        method: .breast,
                        substance: .breastMilk,
                        displayUnit: preferredUnit,
                        side: targetSide,
                        leftDurationSeconds: 0,
                        rightDurationSeconds: 0,
                        lastSide: targetSide,
                        isTimerActive: true,
                        activeSide: targetSide,
                        activeSegmentStartedAt: now
                    )
                )
            )
            activeNursing = ActiveNursingSession(
                eventId: openEvent.id,
                startedAt: now,
                leftAccumulatedSeconds: 0,
                rightAccumulatedSeconds: 0,
                activeSide: targetSide,
                activeSegmentStartedAt: now,
                lastActiveSide: targetSide
            )
            appendEvents([openEvent])
            return
        }

        let elapsed = session.elapsedSeconds(asOf: now)
        let nextActiveSide: BreastSide?
        let nextActiveSegmentStartedAt: Date?
        let nextLastSide: BreastSide?
        if session.activeSide == targetSide {
            nextActiveSide = nil
            nextActiveSegmentStartedAt = nil
            nextLastSide = session.lastActiveSide ?? targetSide
        } else {
            nextActiveSide = targetSide
            nextActiveSegmentStartedAt = now
            nextLastSide = targetSide
        }

        let resolvedLastSide: BreastSide? = (nextLastSide == .left || nextLastSide == .right) ? nextLastSide : nil
        let resolvedSide = derivedNursingSide(
            leftSeconds: elapsed.left,
            rightSeconds: elapsed.right,
            activeSide: nextActiveSide,
            lastSide: resolvedLastSide
        )

        let liveMeta = FeedingMetadata(
            method: .breast,
            substance: .breastMilk,
            amountMl: nil,
            displayUnit: preferredUnit,
            side: resolvedSide,
            durationMinutes: nil,
            leftDurationSeconds: Int(elapsed.left.rounded()),
            rightDurationSeconds: Int(elapsed.right.rounded()),
            lastSide: resolvedLastSide,
            isTimerActive: true,
            activeSide: nextActiveSide,
            activeSegmentStartedAt: nextActiveSegmentStartedAt
        )

        let backingEventId: UUID
        if let existingId = session.eventId,
           let idx = events.firstIndex(where: { $0.id == existingId && $0.deletedAt == nil })
        {
            var updated = events[idx]
            updated.startedAt = session.startedAt
            updated.endedAt = nil
            updated.metadata = .feeding(liveMeta)
            updated.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
            updated.updatedBy = currentUserId
            events[idx] = updated
            backingEventId = updated.id
            enqueueEventOutbox(updated, operation: .upsert)
        } else if let idx = latestOpenNursingEventIndex() {
            var updated = events[idx]
            updated.startedAt = session.startedAt
            updated.endedAt = nil
            updated.metadata = .feeding(liveMeta)
            updated.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
            updated.updatedBy = currentUserId
            events[idx] = updated
            backingEventId = updated.id
            enqueueEventOutbox(updated, operation: .upsert)
        } else {
            let openEvent = makeEvent(
                type: .feeding,
                startedAt: session.startedAt,
                endedAt: nil,
                metadata: .feeding(liveMeta)
            )
            events.append(openEvent)
            backingEventId = openEvent.id
            enqueueEventOutbox(openEvent, operation: .upsert)
        }

        activeNursing = ActiveNursingSession(
            eventId: backingEventId,
            startedAt: session.startedAt,
            leftAccumulatedSeconds: elapsed.left,
            rightAccumulatedSeconds: elapsed.right,
            activeSide: nextActiveSide,
            activeSegmentStartedAt: nextActiveSegmentStartedAt,
            lastActiveSide: resolvedLastSide ?? nextLastSide
        )
        persistState()
        triggerBackgroundFlush()
    }

    @discardableResult
    public func finishNursing() -> EventDTO? {
        refreshWallClockIfLive()
        guard let session = activeNursing else { return nil }
        let elapsed = session.elapsedSeconds(asOf: now)

        let both = elapsed.left > 0 && elapsed.right > 0
        let side: BreastSide = both
            ? .both
            : (elapsed.left > 0
                ? .left
                : (elapsed.right > 0 ? .right : (session.lastActiveSide ?? session.activeSide ?? .left)))
        let rawLastSide = session.lastActiveSide ?? session.activeSide ?? (side == .both ? nil : side)
        let resolvedLastSide: BreastSide? = (rawLastSide == .left || rawLastSide == .right) ? rawLastSide : nil

        let leftSec = Int(elapsed.left.rounded())
        let rightSec = Int(elapsed.right.rounded())
        let leftMinutes = max(1, Int((elapsed.left / 60.0).rounded()))
        let rightMinutes = max(1, Int((elapsed.right / 60.0).rounded()))
        let totalMinutes = both ? (leftMinutes + rightMinutes) : max(1, Int((elapsed.total / 60.0).rounded()))

        let completedMetadata = FeedingMetadata(
            method: .breast,
            substance: .breastMilk,
            amountMl: nil,
            displayUnit: preferredUnit,
            side: side,
            durationMinutes: Double(totalMinutes),
            leftDurationSeconds: leftSec,
            rightDurationSeconds: rightSec,
            lastSide: resolvedLastSide,
            isTimerActive: nil,
            activeSide: nil,
            activeSegmentStartedAt: nil
        )

        let backingIndex: Int? = {
            if let eventId = session.eventId,
               let idx = events.firstIndex(where: { $0.id == eventId })
            {
                return idx
            }
            return latestOpenNursingEventIndex()
        }()

        if let openIndex = backingIndex {
            var completed = events[openIndex]
            completed.startedAt = session.startedAt
            completed.endedAt = max(now, session.startedAt)
            completed.deletedAt = nil
            completed.metadata = .feeding(completedMetadata)
            completed.updatedAt = nextMonotonicUpdatedAt(after: events[openIndex].updatedAt)
            completed.updatedBy = currentUserId
            events[openIndex] = completed

            let pausedBackup = ActiveNursingSession(
                eventId: completed.id,
                startedAt: session.startedAt,
                leftAccumulatedSeconds: elapsed.left,
                rightAccumulatedSeconds: elapsed.right,
                activeSide: nil,
                activeSegmentStartedAt: nil,
                lastActiveSide: resolvedLastSide
            )

            activeNursing = nil
            enqueueEventOutbox(completed, operation: .upsert)
            persistState()
            triggerBackgroundFlush()

            showToast("Nursing logged · \(totalMinutes)m") { [weak self] in
                guard let self else { return }
                if let idx = self.events.firstIndex(where: { $0.id == completed.id }) {
                    var reopened = completed
                    reopened.endedAt = nil
                    reopened.deletedAt = nil
                    reopened.metadata = .feeding(
                        FeedingMetadata(
                            method: .breast,
                            substance: .breastMilk,
                            amountMl: nil,
                            displayUnit: self.preferredUnit,
                            side: side,
                            durationMinutes: nil,
                            leftDurationSeconds: leftSec,
                            rightDurationSeconds: rightSec,
                            lastSide: resolvedLastSide,
                            isTimerActive: true,
                            activeSide: nil,
                            activeSegmentStartedAt: nil
                        )
                    )
                    reopened.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[idx].updatedAt)
                    reopened.updatedBy = self.currentUserId
                    self.events[idx] = reopened
                    self.enqueueEventOutbox(reopened, operation: .upsert)
                }
                self.activeNursing = pausedBackup
                self.persistState()
                self.triggerBackgroundFlush()
            }
            return completed
        }

        // Legacy fallback when `activeNursing` existed without a backing open-ended event
        let pausedBackup = ActiveNursingSession(
            eventId: nil,
            startedAt: session.startedAt,
            leftAccumulatedSeconds: elapsed.left,
            rightAccumulatedSeconds: elapsed.right,
            activeSide: nil,
            activeSegmentStartedAt: nil,
            lastActiveSide: resolvedLastSide
        )
        let event = makeEvent(
            type: .feeding,
            startedAt: session.startedAt,
            endedAt: max(now, session.startedAt),
            metadata: .feeding(completedMetadata)
        )

        activeNursing = nil
        appendEvents([event])
        showToast("Nursing logged · \(totalMinutes)m") { [weak self] in
            guard let self else { return }
            self.removeNewlyCreatedEvents(ids: [event.id])
            self.activeNursing = pausedBackup
            self.persistState()
        }
        return event
    }

    public func discardNursing() {
        refreshWallClockIfLive()
        guard let session = activeNursing else { return }
        let elapsed = session.elapsedSeconds(asOf: now)
        let rawLastSide = session.lastActiveSide ?? session.activeSide
        let resolvedLastSide: BreastSide? = (rawLastSide == .left || rawLastSide == .right) ? rawLastSide : nil
        let leftSec = Int(elapsed.left.rounded())
        let rightSec = Int(elapsed.right.rounded())
        let resolvedSide = derivedNursingSide(
            leftSeconds: elapsed.left,
            rightSeconds: elapsed.right,
            activeSide: nil,
            lastSide: resolvedLastSide
        )

        let backingIndex: Int? = {
            if let eventId = session.eventId,
               let idx = events.firstIndex(where: { $0.id == eventId })
            {
                return idx
            }
            return latestOpenNursingEventIndex()
        }()
        let backedSnapshot = backingIndex.map { events[$0] }

        let pausedBackup = ActiveNursingSession(
            eventId: backedSnapshot?.id ?? session.eventId,
            startedAt: session.startedAt,
            leftAccumulatedSeconds: elapsed.left,
            rightAccumulatedSeconds: elapsed.right,
            activeSide: nil,
            activeSegmentStartedAt: nil,
            lastActiveSide: resolvedLastSide ?? rawLastSide
        )

        activeNursing = nil

        if let idx = backingIndex {
            let targetId = events[idx].id
            if hasLiveSession {
                var softDeleted = events[idx]
                softDeleted.deletedAt = now
                softDeleted.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
                softDeleted.updatedBy = currentUserId
                events[idx] = softDeleted
                enqueueEventOutbox(softDeleted, operation: .delete)
                persistState()
                triggerBackgroundFlush()
            } else {
                removeNewlyCreatedEvents(ids: [targetId])
            }
        } else {
            persistState()
        }

        showToast("Nursing timer discarded") { [weak self] in
            guard let self else { return }
            if let snapshot = backedSnapshot {
                let existingIdx = self.events.firstIndex(where: { $0.id == snapshot.id })
                let baselineUpdatedAt = existingIdx.map { self.events[$0].updatedAt } ?? snapshot.updatedAt
                var restored = snapshot
                restored.startedAt = session.startedAt
                restored.endedAt = nil
                restored.deletedAt = nil
                restored.metadata = .feeding(
                    FeedingMetadata(
                        method: .breast,
                        substance: .breastMilk,
                        amountMl: nil,
                        displayUnit: self.preferredUnit,
                        side: resolvedSide,
                        durationMinutes: nil,
                        leftDurationSeconds: leftSec,
                        rightDurationSeconds: rightSec,
                        lastSide: resolvedLastSide,
                        isTimerActive: true,
                        activeSide: nil,
                        activeSegmentStartedAt: nil
                    )
                )
                restored.updatedAt = self.nextMonotonicUpdatedAt(after: baselineUpdatedAt)
                restored.updatedBy = self.currentUserId
                if let idx = existingIdx {
                    self.events[idx] = restored
                } else {
                    self.events.append(restored)
                }
                self.enqueueEventOutbox(restored, operation: .upsert)
            }
            self.activeNursing = pausedBackup
            self.persistState()
            self.triggerBackgroundFlush()
        }
    }

    @discardableResult
    public func logManualNursing(
        startedAt: Date,
        leftMinutes: Double,
        rightMinutes: Double,
        lastSide: BreastSide? = nil,
        notes: String? = nil
    ) -> EventDTO {
        let clampedLeft = Self.sanitizeDurationMinutes(leftMinutes)
        let clampedRight = Self.sanitizeDurationMinutes(rightMinutes)
        let total = min(clampedLeft + clampedRight, 1_440.0)
        let side: BreastSide = {
            if clampedLeft > 0 && clampedRight > 0 { return .both }
            if clampedLeft > 0 { return .left }
            if clampedRight > 0 { return .right }
            return .left
        }()
        let resolvedLastSide: BreastSide? = {
            if side == .both {
                return (lastSide == .left || lastSide == .right) ? lastSide : nil
            }
            return side
        }()
        let leftSeconds = clampedLeft > 0 ? Int((clampedLeft * 60.0).rounded()) : nil
        let rightSeconds = clampedRight > 0 ? Int((clampedRight * 60.0).rounded()) : nil
        let endedAt = startedAt.addingTimeInterval(total * 60.0)
        let event = makeEvent(
            type: .feeding,
            startedAt: startedAt,
            endedAt: endedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .feeding(
                FeedingMetadata(
                    method: .breast,
                    substance: .breastMilk,
                    amountMl: nil,
                    displayUnit: preferredUnit,
                    side: side,
                    durationMinutes: total,
                    leftDurationSeconds: leftSeconds,
                    rightDurationSeconds: rightSeconds,
                    lastSide: resolvedLastSide
                )
            )
        )
        let minText = FormattingHelpers.formatNumber(total, maxFractionDigits: 1)
        commitNewEvents([event], toastMessage: "Nursing logged · \(minText)m")
        return event
    }

    @discardableResult
    public func logManualNursing(
        startedAt: Date,
        minutes: Double,
        side: BreastSide,
        lastSide: BreastSide? = nil,
        notes: String? = nil
    ) -> EventDTO {
        let clampedMinutes = Self.sanitizeDurationMinutes(minutes)
        let endedAt = startedAt.addingTimeInterval(clampedMinutes * 60.0)
        let resolvedLastSide: BreastSide? = {
            if side == .both {
                return (lastSide == .left || lastSide == .right) ? lastSide : nil
            }
            return side
        }()
        let sideSeconds = clampedMinutes > 0 ? Int((clampedMinutes * 60.0).rounded()) : nil
        let leftSeconds = (side == .left) ? sideSeconds : nil
        let rightSeconds = (side == .right) ? sideSeconds : nil
        let event = makeEvent(
            type: .feeding,
            startedAt: startedAt,
            endedAt: endedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .feeding(
                FeedingMetadata(
                    method: .breast,
                    substance: .breastMilk,
                    amountMl: nil,
                    displayUnit: preferredUnit,
                    side: side,
                    durationMinutes: clampedMinutes,
                    leftDurationSeconds: leftSeconds,
                    rightDurationSeconds: rightSeconds,
                    lastSide: resolvedLastSide
                )
            )
        )
        let minText = FormattingHelpers.formatNumber(clampedMinutes, maxFractionDigits: 1)
        commitNewEvents([event], toastMessage: "Nursing logged · \(minText)m")
        return event
    }

    // MARK: - Pump Timer Actions (Multi-Device Live Sync)

    public func tapPumpSide(_ side: BreastSide) {
        refreshWallClockIfLive()
        let targetIsRight = (side == .right)
        guard let session = activePump else {
            var newSession = ActivePumpSession(
                eventId: nil,
                startedAt: now,
                leftAccumulatedSeconds: 0,
                rightAccumulatedSeconds: 0,
                leftSegmentStartedAt: targetIsRight ? nil : now,
                rightSegmentStartedAt: targetIsRight ? now : nil,
                sessionAccumulatedSeconds: 0,
                sessionSegmentStartedAt: now
            )
            let openEvent = makeEvent(
                type: .pump,
                startedAt: now,
                endedAt: nil,
                metadata: .pump(makeLivePumpMetadata(for: newSession, asOf: now))
            )
            newSession.eventId = openEvent.id
            activePump = newSession
            appendEvents([openEvent])
            reschedulePumpNotifications()
            return
        }

        let wasRunning = session.isRunning
        let elapsed = session.elapsedSeconds(asOf: now)

        var newLeftAccum = session.leftAccumulatedSeconds
        var newRightAccum = session.rightAccumulatedSeconds
        var newLeftSeg = session.leftSegmentStartedAt
        var newRightSeg = session.rightSegmentStartedAt

        if targetIsRight {
            if session.isRightRunning {
                newRightAccum = elapsed.right
                newRightSeg = nil
            } else {
                newRightSeg = now
            }
        } else {
            if session.isLeftRunning {
                newLeftAccum = elapsed.left
                newLeftSeg = nil
            } else {
                newLeftSeg = now
            }
        }

        let nowRunning = (newLeftSeg != nil) || (newRightSeg != nil)
        let newSessionAccum: TimeInterval
        let newSessionSeg: Date?

        if !wasRunning && nowRunning {
            newSessionAccum = session.sessionAccumulatedSeconds
            newSessionSeg = now
        } else if wasRunning && !nowRunning {
            let delta = max(0, now.timeIntervalSince(session.sessionSegmentStartedAt ?? session.startedAt))
            newSessionAccum = session.sessionAccumulatedSeconds + delta
            newSessionSeg = nil
        } else {
            newSessionAccum = session.sessionAccumulatedSeconds
            newSessionSeg = session.sessionSegmentStartedAt
        }

        var updatedSession = ActivePumpSession(
            eventId: session.eventId,
            startedAt: session.startedAt,
            leftAccumulatedSeconds: newLeftAccum,
            rightAccumulatedSeconds: newRightAccum,
            leftSegmentStartedAt: newLeftSeg,
            rightSegmentStartedAt: newRightSeg,
            sessionAccumulatedSeconds: newSessionAccum,
            sessionSegmentStartedAt: newSessionSeg
        )
        let backingEventId = upsertLivePumpEvent(for: updatedSession)
        updatedSession.eventId = backingEventId
        activePump = updatedSession
        persistState()
        triggerBackgroundFlush()
        reschedulePumpNotifications()
    }

    public func togglePumpBoth() {
        refreshWallClockIfLive()
        guard let session = activePump else {
            var newSession = ActivePumpSession(
                eventId: nil,
                startedAt: now,
                leftAccumulatedSeconds: 0,
                rightAccumulatedSeconds: 0,
                leftSegmentStartedAt: now,
                rightSegmentStartedAt: now,
                sessionAccumulatedSeconds: 0,
                sessionSegmentStartedAt: now
            )
            let openEvent = makeEvent(
                type: .pump,
                startedAt: now,
                endedAt: nil,
                metadata: .pump(makeLivePumpMetadata(for: newSession, asOf: now))
            )
            newSession.eventId = openEvent.id
            activePump = newSession
            appendEvents([openEvent])
            reschedulePumpNotifications()
            return
        }

        var updatedSession: ActivePumpSession
        if session.isRunning {
            let elapsed = session.elapsedSeconds(asOf: now)
            let sessionDelta = max(0, now.timeIntervalSince(session.sessionSegmentStartedAt ?? session.startedAt))
            updatedSession = ActivePumpSession(
                eventId: session.eventId,
                startedAt: session.startedAt,
                leftAccumulatedSeconds: elapsed.left,
                rightAccumulatedSeconds: elapsed.right,
                leftSegmentStartedAt: nil,
                rightSegmentStartedAt: nil,
                sessionAccumulatedSeconds: session.sessionAccumulatedSeconds + sessionDelta,
                sessionSegmentStartedAt: nil
            )
        } else {
            updatedSession = ActivePumpSession(
                eventId: session.eventId,
                startedAt: session.startedAt,
                leftAccumulatedSeconds: session.leftAccumulatedSeconds,
                rightAccumulatedSeconds: session.rightAccumulatedSeconds,
                leftSegmentStartedAt: now,
                rightSegmentStartedAt: now,
                sessionAccumulatedSeconds: session.sessionAccumulatedSeconds,
                sessionSegmentStartedAt: now
            )
        }

        let backingEventId = upsertLivePumpEvent(for: updatedSession)
        updatedSession.eventId = backingEventId
        activePump = updatedSession
        persistState()
        triggerBackgroundFlush()
        reschedulePumpNotifications()
    }

    public func startOrTogglePumpTimer(side: BreastSide = .both) {
        if side == .both {
            togglePumpBoth()
        } else {
            tapPumpSide(side)
        }
    }

    @discardableResult
    public func finishPumpTimer(
        amount: Double? = nil,
        leftAmount: Double? = nil,
        rightAmount: Double? = nil,
        unit: VolumeUnit? = nil,
        side: BreastSide? = nil,
        notes: String? = nil
    ) -> EventDTO? {
        refreshWallClockIfLive()
        guard let session = activePump else { return nil }
        let elapsed = session.elapsedSeconds(asOf: now)
        let sessionMinutes = max(1, Int((elapsed.session / 60.0).rounded()))
        let leftSec = elapsed.left > 0 ? max(1, Int(elapsed.left.rounded())) : nil
        let rightSec = elapsed.right > 0 ? max(1, Int(elapsed.right.rounded())) : nil
        let effectiveUnit = unit ?? preferredUnit
        let toMl: (Double) -> Double = { value in
            effectiveUnit == .oz ? UnitConversion.ozToMl(value) : value
        }

        let positiveLeftAmount = (leftAmount ?? 0) > 0 ? leftAmount! : 0
        let positiveRightAmount = (rightAmount ?? 0) > 0 ? rightAmount! : 0
        let positiveCombinedAmount = (amount ?? 0) > 0 ? amount! : 0

        let leftMl: Double?
        let rightMl: Double?
        let totalMl: Double?
        let displayTotal: Double?

        if positiveLeftAmount > 0 || positiveRightAmount > 0 {
            leftMl = positiveLeftAmount > 0 ? toMl(positiveLeftAmount) : nil
            rightMl = positiveRightAmount > 0 ? toMl(positiveRightAmount) : nil
            totalMl = (leftMl ?? 0) + (rightMl ?? 0)
            displayTotal = positiveLeftAmount + positiveRightAmount
        } else if positiveCombinedAmount > 0 {
            leftMl = nil
            rightMl = nil
            totalMl = toMl(positiveCombinedAmount)
            displayTotal = positiveCombinedAmount
        } else {
            leftMl = nil
            rightMl = nil
            totalMl = nil
            displayTotal = nil
        }

        let effectiveSide: BreastSide = {
            if let explicit = side {
                return explicit
            }
            let hasLeft = (leftSec ?? 0) > 0 || (leftMl ?? 0) > 0 || session.isLeftRunning
            let hasRight = (rightSec ?? 0) > 0 || (rightMl ?? 0) > 0 || session.isRightRunning
            if hasLeft && hasRight { return .both }
            if hasLeft { return .left }
            if hasRight { return .right }
            return .both
        }()

        let completedMetadata = PumpMetadata(
            amountMl: totalMl,
            displayUnit: effectiveUnit,
            side: effectiveSide,
            durationMinutes: Double(sessionMinutes),
            leftAmountMl: leftMl,
            rightAmountMl: rightMl,
            leftDurationSeconds: leftSec,
            rightDurationSeconds: rightSec,
            isTimerActive: nil,
            leftSegmentStartedAt: nil,
            rightSegmentStartedAt: nil,
            sessionAccumulatedSeconds: nil,
            sessionSegmentStartedAt: nil
        )

        let toastMessage: String
        if let displayTotal {
            let amountLabel = FormattingHelpers.formatAmount(displayTotal, unit: effectiveUnit)
            toastMessage = "Pump logged · \(amountLabel) · \(sessionMinutes)m"
        } else {
            toastMessage = "Pump logged · \(sessionMinutes)m"
        }

        let backingIndex: Int? = {
            if let eventId = session.eventId,
               let idx = events.firstIndex(where: { $0.id == eventId })
            {
                return idx
            }
            return latestOpenPumpEventIndex()
        }()

        if let openIndex = backingIndex {
            let previousNotes = events[openIndex].notes
            var completed = events[openIndex]
            completed.startedAt = session.startedAt
            completed.endedAt = max(now, session.startedAt)
            completed.notes = trimmedNonEmpty(notes)
            completed.deletedAt = nil
            completed.metadata = .pump(completedMetadata)
            completed.updatedAt = nextMonotonicUpdatedAt(after: events[openIndex].updatedAt)
            completed.updatedBy = currentUserId
            events[openIndex] = completed

            let pausedBackup = ActivePumpSession(
                eventId: completed.id,
                startedAt: session.startedAt,
                leftAccumulatedSeconds: elapsed.left,
                rightAccumulatedSeconds: elapsed.right,
                leftSegmentStartedAt: nil,
                rightSegmentStartedAt: nil,
                sessionAccumulatedSeconds: elapsed.session,
                sessionSegmentStartedAt: nil
            )

            activePump = nil
            enqueueEventOutbox(completed, operation: .upsert)
            persistState()
            triggerBackgroundFlush()
            reschedulePumpNotifications()

            showToast(toastMessage) { [weak self] in
                guard let self else { return }
                if let idx = self.events.firstIndex(where: { $0.id == completed.id }) {
                    var reopened = completed
                    reopened.endedAt = nil
                    reopened.deletedAt = nil
                    reopened.notes = previousNotes
                    reopened.metadata = .pump(self.makeLivePumpMetadata(for: pausedBackup, asOf: self.now))
                    reopened.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[idx].updatedAt)
                    reopened.updatedBy = self.currentUserId
                    self.events[idx] = reopened
                    self.enqueueEventOutbox(reopened, operation: .upsert)
                }
                self.activePump = pausedBackup
                self.persistState()
                self.triggerBackgroundFlush()
                self.reschedulePumpNotifications()
            }
            return completed
        }

        // Legacy fallback when `activePump` existed without a backing open-ended event
        let pausedBackup = ActivePumpSession(
            eventId: nil,
            startedAt: session.startedAt,
            leftAccumulatedSeconds: elapsed.left,
            rightAccumulatedSeconds: elapsed.right,
            leftSegmentStartedAt: nil,
            rightSegmentStartedAt: nil,
            sessionAccumulatedSeconds: elapsed.session,
            sessionSegmentStartedAt: nil
        )
        let event = makeEvent(
            type: .pump,
            startedAt: session.startedAt,
            endedAt: max(now, session.startedAt),
            notes: trimmedNonEmpty(notes),
            metadata: .pump(completedMetadata)
        )

        activePump = nil
        appendEvents([event])
        reschedulePumpNotifications()
        showToast(toastMessage) { [weak self] in
            guard let self else { return }
            self.removeNewlyCreatedEvents(ids: [event.id])
            self.activePump = pausedBackup
            self.persistState()
            self.reschedulePumpNotifications()
        }
        return event
    }

    public func discardPumpTimer() {
        refreshWallClockIfLive()
        guard let session = activePump else { return }
        let elapsed = session.elapsedSeconds(asOf: now)

        let backingIndex: Int? = {
            if let eventId = session.eventId,
               let idx = events.firstIndex(where: { $0.id == eventId })
            {
                return idx
            }
            return latestOpenPumpEventIndex()
        }()
        let backedSnapshot = backingIndex.map { events[$0] }

        let pausedBackup = ActivePumpSession(
            eventId: backedSnapshot?.id ?? session.eventId,
            startedAt: session.startedAt,
            leftAccumulatedSeconds: elapsed.left,
            rightAccumulatedSeconds: elapsed.right,
            leftSegmentStartedAt: nil,
            rightSegmentStartedAt: nil,
            sessionAccumulatedSeconds: elapsed.session,
            sessionSegmentStartedAt: nil
        )

        activePump = nil

        if let idx = backingIndex {
            let targetId = events[idx].id
            if hasLiveSession {
                var softDeleted = events[idx]
                softDeleted.deletedAt = now
                softDeleted.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
                softDeleted.updatedBy = currentUserId
                events[idx] = softDeleted
                enqueueEventOutbox(softDeleted, operation: .delete)
                persistState()
                triggerBackgroundFlush()
            } else {
                removeNewlyCreatedEvents(ids: [targetId])
            }
        } else {
            persistState()
        }
        reschedulePumpNotifications()

        showToast("Pump timer discarded") { [weak self] in
            guard let self else { return }
            if let snapshot = backedSnapshot {
                let existingIdx = self.events.firstIndex(where: { $0.id == snapshot.id })
                let baselineUpdatedAt = existingIdx.map { self.events[$0].updatedAt } ?? snapshot.updatedAt
                var restored = snapshot
                restored.startedAt = session.startedAt
                restored.endedAt = nil
                restored.deletedAt = nil
                restored.metadata = .pump(self.makeLivePumpMetadata(for: pausedBackup, asOf: self.now))
                restored.updatedAt = self.nextMonotonicUpdatedAt(after: baselineUpdatedAt)
                restored.updatedBy = self.currentUserId
                if let idx = existingIdx {
                    self.events[idx] = restored
                } else {
                    self.events.append(restored)
                }
                self.enqueueEventOutbox(restored, operation: .upsert)
            }
            self.activePump = pausedBackup
            self.persistState()
            self.triggerBackgroundFlush()
            self.reschedulePumpNotifications()
        }
    }

    // MARK: - Daily Care Logging Actions

    @discardableResult
    public func logBottle(
        startedAt: Date,
        amount: Double,
        unit: VolumeUnit,
        substance: FeedingSubstance,
        includeVitaminD: Bool = false,
        notes: String? = nil
    ) -> [EventDTO] {
        let amountMl = unit == .oz ? UnitConversion.ozToMl(amount) : amount
        let bottle = makeEvent(
            type: .feeding,
            startedAt: startedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .feeding(
                FeedingMetadata(
                    method: .bottle,
                    substance: substance,
                    amountMl: amountMl,
                    displayUnit: unit
                )
            )
        )

        var batch = [bottle]
        if includeVitaminD {
            let vitD = makeEvent(
                type: .medicine,
                startedAt: startedAt,
                metadata: .medicine(
                    MedicineMetadata(
                        name: "Vitamin D",
                        category: .supplement,
                        dose: 1,
                        unit: .drops
                    )
                )
            )
            batch.append(vitD)
        }

        let amountLabel = FormattingHelpers.formatAmount(amount, unit: unit)
        commitNewEvents(batch, toastMessage: "Bottle logged · \(amountLabel)")
        return batch
    }

    @discardableResult
    public func logPump(
        startedAt: Date,
        amount: Double = 0,
        unit: VolumeUnit,
        side: BreastSide? = nil,
        durationMinutes: Double? = nil,
        leftAmount: Double? = nil,
        rightAmount: Double? = nil,
        leftDurationMinutes: Double? = nil,
        rightDurationMinutes: Double? = nil,
        notes: String? = nil
    ) -> EventDTO {
        let maxInputVolume = unit == .oz ? UnitConversion.mlToOz(10_000.0) : 10_000.0
        let toMl: (Double) -> Double = { value in
            let rawMl = unit == .oz ? UnitConversion.ozToMl(value) : value
            return Self.sanitizeVolumeMl(rawMl)
        }

        let safeAmount = Self.sanitizeVolumeInput(amount, unit: unit)
        let positiveLeftAmount: Double = {
            guard let leftAmount, leftAmount.isFinite, leftAmount > 0 else { return 0 }
            return Self.sanitizeVolumeInput(leftAmount, unit: unit)
        }()
        let positiveRightAmount: Double = {
            guard let rightAmount, rightAmount.isFinite, rightAmount > 0 else { return 0 }
            return Self.sanitizeVolumeInput(rightAmount, unit: unit)
        }()

        let leftMl: Double?
        let rightMl: Double?
        let totalMl: Double?
        let displayTotal: Double?

        if positiveLeftAmount > 0 || positiveRightAmount > 0 {
            leftMl = positiveLeftAmount > 0 ? toMl(positiveLeftAmount) : nil
            rightMl = positiveRightAmount > 0 ? toMl(positiveRightAmount) : nil
            totalMl = Self.sanitizeVolumeMl((leftMl ?? 0) + (rightMl ?? 0))
            displayTotal = min(positiveLeftAmount + positiveRightAmount, maxInputVolume)
        } else if safeAmount > 0 {
            leftMl = nil
            rightMl = nil
            totalMl = toMl(safeAmount)
            displayTotal = safeAmount
        } else {
            leftMl = nil
            rightMl = nil
            totalMl = nil
            displayTotal = nil
        }

        let leftDur: Double? = leftDurationMinutes.flatMap { value in
            let sanitized = Self.sanitizeDurationMinutes(value)
            return sanitized > 0 ? sanitized : nil
        }
        let rightDur: Double? = rightDurationMinutes.flatMap { value in
            let sanitized = Self.sanitizeDurationMinutes(value)
            return sanitized > 0 ? sanitized : nil
        }
        let leftSec: Int? = leftDur.map { max(1, Int(($0 * 60.0).rounded())) }
        let rightSec: Int? = rightDur.map { max(1, Int(($0 * 60.0).rounded())) }

        let effectiveDuration: Double? = {
            if let explicit = durationMinutes {
                let sanitized = Self.sanitizeDurationMinutes(explicit)
                if sanitized > 0 {
                    return sanitized
                }
            }
            if leftDur != nil || rightDur != nil {
                return max(leftDur ?? 0, rightDur ?? 0)
            }
            return nil
        }()

        let resolvedAmountMl: Double? = {
            if let totalMl {
                return totalMl
            }
            return effectiveDuration == nil ? 0 : nil
        }()

        let effectiveSide: BreastSide = {
            if let explicit = side {
                return explicit
            }
            let hasLeft = (leftMl ?? 0) > 0 || (leftSec ?? 0) > 0
            let hasRight = (rightMl ?? 0) > 0 || (rightSec ?? 0) > 0
            if hasLeft && hasRight { return .both }
            if hasLeft { return .left }
            if hasRight { return .right }
            return .both
        }()

        let endedAt = effectiveDuration.map { startedAt.addingTimeInterval($0 * 60.0) }
        let event = makeEvent(
            type: .pump,
            startedAt: startedAt,
            endedAt: endedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .pump(
                PumpMetadata(
                    amountMl: resolvedAmountMl,
                    displayUnit: unit,
                    side: effectiveSide,
                    durationMinutes: effectiveDuration,
                    leftAmountMl: leftMl,
                    rightAmountMl: rightMl,
                    leftDurationSeconds: leftSec,
                    rightDurationSeconds: rightSec
                )
            )
        )
        let toastMessage: String
        if let displayTotal, let mins = effectiveDuration {
            let amountLabel = FormattingHelpers.formatAmount(displayTotal, unit: unit)
            toastMessage = "Pump logged · \(amountLabel) · \(max(1, Int(mins.rounded())))m"
        } else if let mins = effectiveDuration {
            toastMessage = "Pump logged · \(max(1, Int(mins.rounded())))m"
        } else {
            let amountLabel = FormattingHelpers.formatAmount(displayTotal ?? 0, unit: unit)
            toastMessage = "Pump logged · \(amountLabel)"
        }
        commitNewEvents([event], toastMessage: toastMessage)
        return event
    }

    @discardableResult
    public func logDiaper(
        startedAt: Date,
        pee: DiaperSize?,
        poop: DiaperSize?,
        rash: Bool = false,
        notes: String? = nil,
        poopColor: PoopColor? = nil,
        poopConsistency: PoopConsistency? = nil
    ) -> EventDTO {
        let effectivePoopColor = poop == nil ? nil : poopColor
        let effectivePoopConsistency = poop == nil ? nil : poopConsistency
        let event = makeEvent(
            type: .diaper,
            startedAt: startedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .diaper(
                DiaperMetadata(
                    peeSize: pee,
                    poopSize: poop,
                    rash: rash,
                    poopColor: effectivePoopColor,
                    poopConsistency: effectivePoopConsistency
                )
            )
        )
        let detail = eventDetail(for: event)
        commitNewEvents([event], toastMessage: "Diaper logged · \(detail)")
        return event
    }

    @discardableResult
    public func logMeal(
        startedAt: Date,
        slot: MealSlot,
        ate: String? = nil,
        portion: PortionEaten? = nil
    ) -> EventDTO {
        let event = makeEvent(
            type: .meal,
            startedAt: startedAt,
            notes: trimmedNonEmpty(ate),
            metadata: .meal(MealMetadata(mealSlot: slot, portionEaten: portion))
        )
        commitNewEvents([event], toastMessage: "\(eventTitle(for: event)) logged")
        return event
    }

    @discardableResult
    public func logBath(
        startedAt: Date,
        washedHair: Bool,
        notes: String? = nil
    ) -> EventDTO {
        let event = makeEvent(
            type: .bath,
            startedAt: startedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .bath(BathMetadata(washedHair: washedHair))
        )
        commitNewEvents([event], toastMessage: "Bath logged")
        return event
    }

    @discardableResult
    public func logMedicine(
        startedAt: Date,
        name: String,
        category: MedicineCategory,
        dose: Double? = nil,
        unit: DoseUnit? = nil,
        notes: String? = nil
    ) -> EventDTO {
        let cleanName = trimmedNonEmpty(name) ?? "Meds & care"
        let effectiveDose = category == .topical ? nil : dose
        let effectiveUnit = (category == .topical || effectiveDose == nil) ? nil : unit
        let event = makeEvent(
            type: .medicine,
            startedAt: startedAt,
            notes: trimmedNonEmpty(notes),
            metadata: .medicine(
                MedicineMetadata(
                    name: cleanName,
                    category: category,
                    dose: effectiveDose,
                    unit: effectiveUnit
                )
            )
        )
        commitNewEvents([event], toastMessage: "\(cleanName) logged")
        return event
    }

    @discardableResult
    public func logNote(startedAt: Date, text: String) -> EventDTO {
        let event = makeEvent(
            type: .note,
            startedAt: startedAt,
            notes: trimmedNonEmpty(text),
            metadata: .note(NoteMetadata())
        )
        commitNewEvents([event], toastMessage: "Note saved")
        return event
    }

    // MARK: - Edit & Soft-Delete with Undo

    public func updateEvent(_ updated: EventDTO) {
        refreshWallClockIfLive()
        guard let index = events.firstIndex(where: { $0.id == updated.id }) else { return }
        let previous = events[index]
        let affectsPump = (previous.eventType == .pump || updated.eventType == .pump)
        var stamped = updated
        stamped.updatedAt = nextMonotonicUpdatedAt(after: previous.updatedAt)
        stamped.updatedBy = currentUserId
        events[index] = stamped

        enqueueEventOutbox(stamped, operation: .upsert)
        persistState()
        triggerBackgroundFlush()
        if affectsPump {
            reschedulePumpNotifications()
        }

        let title = eventTitle(for: stamped)
        showToast("\(title) updated") { [weak self] in
            guard let self, let idx = self.events.firstIndex(where: { $0.id == previous.id }) else { return }
            var restored = previous
            restored.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[idx].updatedAt)
            restored.updatedBy = self.currentUserId
            self.events[idx] = restored
            self.enqueueEventOutbox(restored, operation: .upsert)
            self.persistState()
            self.triggerBackgroundFlush()
            if affectsPump {
                self.reschedulePumpNotifications()
            }
        }
    }

    public func deleteEvent(_ event: EventDTO) {
        refreshWallClockIfLive()
        guard let index = events.firstIndex(where: { $0.id == event.id }) else { return }
        let previous = events[index]
        let affectsPump = (previous.eventType == .pump)
        let title = eventTitle(for: previous)

        var softDeleted = previous
        softDeleted.deletedAt = now
        softDeleted.updatedAt = nextMonotonicUpdatedAt(after: previous.updatedAt)
        softDeleted.updatedBy = currentUserId
        events[index] = softDeleted

        enqueueEventOutbox(softDeleted, operation: .delete)
        persistState()
        triggerBackgroundFlush()
        if affectsPump {
            reschedulePumpNotifications()
        }

        showToast("\(title) deleted") { [weak self] in
            guard let self, let idx = self.events.firstIndex(where: { $0.id == previous.id }) else { return }
            var restored = previous
            restored.deletedAt = nil
            restored.updatedAt = self.nextMonotonicUpdatedAt(after: self.events[idx].updatedAt)
            restored.updatedBy = self.currentUserId
            self.events[idx] = restored
            self.enqueueEventOutbox(restored, operation: .upsert)
            self.persistState()
            self.triggerBackgroundFlush()
            if affectsPump {
                self.reschedulePumpNotifications()
            }
        }
    }

    // MARK: - Paper Scan Review & Live OCR Pipeline

    public func addScannedSheet(_ sheet: ScannedSheetRecord) {
        scannedSheets.insert(sheet, at: 0)
        persistState()
    }

    /// Compresses a caregiver sheet photo, uploads it to Cloudflare R2 via presigned URL, runs live VLM extraction,
    /// and maps the extracted drafts (including `+ VIT D` companion suggestions & ambiguities) into a reviewable sheet.
    /// Falls back cleanly to a local sheet when offline / not signed in.
    public func processScannedPhotoAsync(
        _ rawData: Data,
        fallbackDrafts: [ScanReviewDraftItem] = []
    ) async throws -> ScannedSheetRecord {
        let compressed = ImageCompressor.compressForScanUpload(rawData)

        guard hasLiveSession, let apiClient else {
            let clock = FormattingHelpers.formatClock(now, timeZone: profileTimeZone)
            let localSheet = ScannedSheetRecord(
                title: "Grandma's sheet, \(clock)",
                subtitle: Self.buildScanSubtitle(from: fallbackDrafts),
                listLabel: "Today, \(clock)",
                scannedAt: now,
                status: .pendingReview,
                drafts: fallbackDrafts,
                previewLines: [],
                imageData: compressed.data,
                confirmedEntryCount: 0,
                scanDate: Self.formatCalendarDateISO(now, timeZone: profileTimeZone)
            )
            addScannedSheet(localSheet)
            return localSheet
        }

        isProcessingScan = true
        defer { isProcessingScan = false }

        let presign = try await performAuthorized { token in
            try await apiClient.presignScan(
                PresignUploadRequest(
                    profileId: self.profile.id,
                    contentType: compressed.contentType,
                    fileSizeBytes: compressed.data.count
                ),
                accessToken: token
            )
        }

        guard let uploadURL = URL(string: presign.uploadUrl) else {
            throw BackendAPIError.invalidURL
        }

        try await apiClient.uploadScanBytes(
            to: uploadURL,
            headers: presign.uploadHeaders,
            data: compressed.data
        )

        let todayISO = Self.formatCalendarDateISO(now, timeZone: profileTimeZone)
        let extractedScan = try await performAuthorized { token in
            try await apiClient.extractScan(
                ExtractPaperScanRequest(
                    scanId: presign.scanId,
                    profileId: self.profile.id,
                    storageKey: presign.storageKey,
                    scanDate: todayISO,
                    timezone: self.profile.defaultTimezone
                ),
                accessToken: token
            )
        }

        let scanTimeZone = TimeZone(identifier: extractedScan.timezone) ?? profileTimeZone
        var mappedDrafts: [ScanReviewDraftItem] = []
        if let extraction = extractedScan.rawExtraction {
            for (index, extractedDraft) in extraction.events.enumerated() {
                let rowDrafts = ScanReviewDraftItem.from(
                    extractedDraft: extractedDraft,
                    rowKey: "row-\(index)",
                    timeZone: scanTimeZone,
                    preferredUnit: preferredUnit
                )
                mappedDrafts.append(contentsOf: rowDrafts)
            }
        }

        let clock = FormattingHelpers.formatClock(now, timeZone: profileTimeZone)
        let record = ScannedSheetRecord(
            id: extractedScan.id,
            title: "Grandma's sheet, \(clock)",
            subtitle: Self.buildScanSubtitle(from: mappedDrafts),
            listLabel: "Today, \(clock)",
            scannedAt: now,
            status: .pendingReview,
            drafts: mappedDrafts,
            previewLines: [],
            imageData: compressed.data,
            confirmedEntryCount: 0,
            scanDate: extractedScan.scanDate,
            sheetNotes: extractedScan.sheetNotes ?? extractedScan.rawExtraction?.sheetNotes
        )

        scannedSheets.removeAll { $0.id == record.id }
        scannedSheets.insert(record, at: 0)
        persistState()
        return record
    }

    @discardableResult
    public func confirmScanReview(sheetId: UUID, drafts: [ScanReviewDraftItem]) -> [EventDTO] {
        confirmScanReviewLocally(sheetId: sheetId, drafts: drafts, enqueueAndFlushOutbox: true)
    }

    /// Optimistically confirms a scanned sheet locally and, when signed in, persists it via `POST /v1/scans/:id/confirm`
    /// so PostgreSQL marks the scan confirmed and broadcasts SSE to all household devices without duplicate pushes.
    @discardableResult
    public func confirmScanReviewAsync(sheetId: UUID, drafts: [ScanReviewDraftItem]) async -> [EventDTO] {
        guard hasLiveSession, let apiClient else {
            return confirmScanReview(sheetId: sheetId, drafts: drafts)
        }

        let existingSheet = scannedSheets.first(where: { $0.id == sheetId })
        let createdEvents = confirmScanReviewLocally(
            sheetId: sheetId,
            drafts: drafts,
            enqueueAndFlushOutbox: false
        )
        guard !createdEvents.isEmpty else {
            return []
        }

        let scanDate = existingSheet?.scanDate
            ?? Self.formatCalendarDateISO(createdEvents.first?.startedAt ?? now, timeZone: profileTimeZone)
        let sheetNotes = existingSheet?.sheetNotes

        let request = ConfirmPaperScanRequest(
            scanId: sheetId,
            profileId: profile.id,
            scanDate: scanDate,
            sheetNotes: sheetNotes,
            events: createdEvents,
            status: .confirmed
        )

        do {
            _ = try await performAuthorized { token in
                try await apiClient.confirmScan(request, accessToken: token)
            }
            lastSyncError = nil
            persistState()
        } catch {
            // Offline fallback: enqueue confirmed events into durable outbox so they still sync when online.
            for event in createdEvents {
                enqueueEventOutbox(event, operation: .upsert)
            }
            lastSyncError = error.localizedDescription
            if isSignedInWithApple {
                syncStatus = .offline(pendingCount: outbox.count)
            }
            persistState()
        }

        return createdEvents
    }

    private func confirmScanReviewLocally(
        sheetId: UUID,
        drafts: [ScanReviewDraftItem],
        enqueueAndFlushOutbox: Bool
    ) -> [EventDTO] {
        let included = drafts.filter(\.isIncluded)
        guard !included.isEmpty, included.allSatisfy({ !$0.hasUnresolvedAmbiguity }) else {
            return []
        }

        var newlyCreatedIds: Set<UUID> = []
        var updatedBackups: [(index: Int, previous: EventDTO)] = []
        var confirmedEvents: [EventDTO] = []

        for draft in included {
            let effectiveStart = draft.effectiveStartedAt
            let adjustedEnd: Date? = {
                guard let endedAt = draft.endedAt else { return nil }
                if effectiveStart != draft.startedAt {
                    let duration = max(0, endedAt.timeIntervalSince(draft.startedAt))
                    return effectiveStart.addingTimeInterval(duration)
                }
                return endedAt
            }()

            let resolvedMetadata: EventMetadata = {
                if case .meal(var meta) = draft.metadata, meta.mealSlot == nil {
                    let excludedId = draft.matchAction == .updateExisting ? draft.matchedEventId : nil
                    meta.mealSlot = classifyMealSlot(for: effectiveStart, excludingEventId: excludedId)
                    return .meal(meta)
                }
                return draft.metadata
            }()

            if draft.matchAction == .updateExisting,
               let matchedId = draft.matchedEventId,
               let existingIdx = events.firstIndex(where: { $0.id == matchedId })
            {
                let previous = events[existingIdx]
                var updated = previous
                updated.startedAt = effectiveStart
                updated.endedAt = adjustedEnd ?? previous.endedAt
                updated.notes = draft.notes ?? previous.notes
                updated.metadata = resolvedMetadata
                updated.source = .paperScan
                updated.scanId = sheetId
                updated.updatedAt = nextMonotonicUpdatedAt(after: previous.updatedAt)
                updated.updatedBy = currentUserId
                events[existingIdx] = updated
                updatedBackups.append((existingIdx, previous))
                confirmedEvents.append(updated)
            } else {
                let created = makeEvent(
                    type: draft.eventType,
                    startedAt: effectiveStart,
                    endedAt: adjustedEnd,
                    notes: draft.notes,
                    metadata: resolvedMetadata,
                    source: .paperScan,
                    scanId: sheetId
                )
                events.append(created)
                newlyCreatedIds.insert(created.id)
                confirmedEvents.append(created)
            }
        }

        let sheetIndex = scannedSheets.firstIndex(where: { $0.id == sheetId })
        let previousSheet = sheetIndex.map { scannedSheets[$0] }
        if let sheetIndex {
            scannedSheets[sheetIndex].status = .confirmed
            scannedSheets[sheetIndex].drafts = drafts
            scannedSheets[sheetIndex].confirmedEntryCount = confirmedEvents.count
            scannedSheets[sheetIndex].subtitle = "Entries saved"
        }

        if enqueueAndFlushOutbox {
            for event in confirmedEvents {
                enqueueEventOutbox(event, operation: .upsert)
            }
            persistState()
            triggerBackgroundFlush()
        } else {
            persistState()
        }

        let count = confirmedEvents.count
        let noun = count == 1 ? "entry" : "entries"
        showToast("\(count) \(noun) saved from Grandma's sheet") { [weak self] in
            guard let self else { return }
            if !newlyCreatedIds.isEmpty {
                self.removeNewlyCreatedEvents(ids: newlyCreatedIds)
            }
            for backup in updatedBackups {
                if let idx = self.events.firstIndex(where: { $0.id == backup.previous.id }) {
                    self.events[idx] = backup.previous
                }
            }
            if let sheetIndex, let previousSheet, sheetIndex < self.scannedSheets.count {
                self.scannedSheets[sheetIndex] = previousSheet
            }
            self.persistState()
        }
        return confirmedEvents
    }

    // MARK: - Portability & Import

    @discardableResult
    public func importHuckleberryCSV(_ csv: String) -> Int {
        let summary = HuckleberryCSVImporter.parseDetailed(
            csvString: csv,
            profileId: profile.id,
            userId: currentUserId,
            timezone: profile.defaultTimezone
        )

        var existingExternalIds = Set(activeEvents.compactMap(\.externalId))
        var newlyAdded: [EventDTO] = []
        for event in summary.events {
            if let extId = event.externalId {
                guard existingExternalIds.insert(extId).inserted else { continue }
            }
            newlyAdded.append(event)
        }

        guard !newlyAdded.isEmpty else {
            showToast("No new entries found in CSV", undo: nil)
            return 0
        }

        let noun = newlyAdded.count == 1 ? "entry" : "entries"
        let baseMessage = "Imported \(newlyAdded.count) \(noun) from Huckleberry"
        let toastMessage = summary.unrecognizedRowCount > 0
            ? "\(baseMessage) (\(summary.unrecognizedRowCount) skipped)"
            : baseMessage
        commitNewEvents(newlyAdded, toastMessage: toastMessage)
        return newlyAdded.count
    }

    @discardableResult
    public func importLosslessJSONData(_ data: Data) throws -> Int {
        let bundle = try DataPortabilityService.importLosslessJSON(data)
        var existingIds = Set(events.map(\.id))
        var existingExternalIds = Set(activeEvents.compactMap(\.externalId))

        var newlyAdded: [EventDTO] = []
        for event in bundle.events {
            if existingIds.contains(event.id) { continue }
            if let extId = event.externalId, existingExternalIds.contains(extId) { continue }
            existingIds.insert(event.id)
            if let extId = event.externalId {
                existingExternalIds.insert(extId)
            }
            newlyAdded.append(event)
        }

        if !newlyAdded.isEmpty {
            let noun = newlyAdded.count == 1 ? "entry" : "entries"
            commitNewEvents(newlyAdded, toastMessage: "Restored \(newlyAdded.count) \(noun) from backup")
        }
        return newlyAdded.count
    }

    public func exportLosslessJSONData() throws -> Data {
        try DataPortabilityService.exportLosslessJSON(
            household: household,
            profile: profile,
            events: activeEvents,
            exportedAt: now
        )
    }

    public func exportPediatricianCSVString() -> String {
        DataPortabilityService.exportPediatricianCSV(
            events: activeEvents,
            timezone: profile.defaultTimezone,
            preferredUnit: preferredUnit
        )
    }

    // MARK: - Live Auth, Household & Account Actions

    /// Executes an authorized backend call with automatic single-flight `401` refresh-token rotation and one retry.
    public func performAuthorized<T>(_ op: (String) async throws -> T) async throws -> T {
        guard apiClient != nil else {
            throw BackendAPIError.networkError("Backend client is not configured.")
        }

        let initialToken: String
        if let current = accessToken, !current.isEmpty {
            initialToken = current
        } else if refreshToken != nil {
            initialToken = try await refreshAccessTokenIfPossible()
        } else {
            throw BackendAPIError.unauthorized
        }

        do {
            return try await op(initialToken)
        } catch BackendAPIError.unauthorized {
            let refreshedToken = try await refreshAccessTokenIfPossible()
            do {
                return try await op(refreshedToken)
            } catch BackendAPIError.unauthorized {
                handleExpiredSession()
                throw BackendAPIError.unauthorized
            }
        }
    }

    /// Completes Sign in with Apple against `POST /v1/auth/apple`, persists rotated tokens in Keychain,
    /// resolves existing households (preferring multi-member / profiled households), or transitions a brand-new user
    /// to `.needsHouseholdSetup` without auto-creating an orphaned household.
    public func completeAppleSignIn(
        identityToken: String,
        rawNonce: String,
        authorizationCode: String? = nil,
        displayName: String? = nil,
        email: String? = nil
    ) async throws {
        guard let apiClient else {
            throw BackendAPIError.networkError("Backend client is not configured.")
        }

        isAuthenticating = true
        defer { isAuthenticating = false }

        do {
            let deviceId = tokenStore.loadOrCreateDeviceId()
            let request = AppleAuthRequest(
                identityToken: identityToken,
                rawNonce: rawNonce,
                authorizationCode: trimmedNonEmpty(authorizationCode),
                displayName: trimmedNonEmpty(displayName),
                deviceId: deviceId,
                deviceName: Self.currentDeviceName(),
                platform: "ios"
            )

            let session = try await apiClient.signInWithApple(request)
            saveSessionTokens(session, deviceId: deviceId)

            currentUserId = session.user.id
            authEmail = trimmedNonEmpty(session.user.primaryEmail) ?? trimmedNonEmpty(email)
            self.displayName = trimmedNonEmpty(session.user.displayName) ?? trimmedNonEmpty(displayName)
            isSignedInWithApple = true
            isDemoPreview = false
            now = Date()
            clockOffset = 0
            lastSyncError = nil

            if !session.households.isEmpty {
                let profiles = try await performAuthorized { token in
                    try await apiClient.listProfiles(accessToken: token)
                }
                let chosenHousehold = Self.selectPreferredHousehold(from: session.households, profiles: profiles)
                    ?? session.households[0]
                household = chosenHousehold

                if let matched = profiles.first(where: { $0.householdId == chosenHousehold.id && $0.deletedAt == nil }) {
                    profile = matched
                } else {
                    profile = try await performAuthorized { token in
                        try await apiClient.createProfile(
                            CreateProfileRequest(
                                householdId: chosenHousehold.id,
                                displayName: "Blythe",
                                defaultTimezone: TimeZone.current.identifier,
                                scheduleConfig: ScheduleConfig()
                            ),
                            accessToken: token
                        )
                    }
                }

                // Clear stale local state before pulling authoritative server history.
                events = []
                scannedSheets = []
                activeNapStart = nil
                activeNapEventId = nil
                activeNursing = nil
                activePump = nil
                outbox = []
                serverWatermark = nil
                lastPushWatermark = nil
                needsForegroundPullBeforeLiveAction = false
                pendingJoinRequest = nil
                hasCompletedHouseholdSetup = true
                sessionStage = .ready
                persistState()

                await pullFromServer()
                startRealtimeSync()
                showToast("Signed in with Apple", undo: nil)
            } else {
                // Brand-new or awaiting-approval user: do NOT auto-create a household.
                stopRealtimeSync()
                let blank = SampleSeedData.makeBlankState(referenceDate: now)
                household = blank.household
                profile = blank.profile
                events = []
                scannedSheets = []
                activeNapStart = nil
                activeNapEventId = nil
                activeNursing = nil
                activePump = nil
                outbox = []
                serverWatermark = nil
                lastPushWatermark = nil
                needsForegroundPullBeforeLiveAction = false
                hasCompletedHouseholdSetup = false
                if let pending = session.pendingJoinRequests?.first(where: { $0.status == .pending }) {
                    pendingJoinRequest = pending
                    sessionStage = .awaitingApproval
                } else {
                    pendingJoinRequest = nil
                    sessionStage = .needsHouseholdSetup
                }
                syncStatus = .localOnly
                persistState()

                showToast("Signed in with Apple", undo: nil)
            }
        } catch {
            lastSyncError = error.localizedDescription
            throw error
        }
    }

    /// Explicitly creates a new household and initial baby profile on Postgres during onboarding,
    /// then transitions the store to `.ready` and starts realtime sync.
    public func createHouseholdAndProfileAsync(
        householdName: String,
        babyName: String,
        birthDate: Date?
    ) async throws {
        guard let apiClient else {
            throw BackendAPIError.networkError("Backend client is not configured.")
        }

        let trimmedBabyName = trimmedNonEmpty(babyName) ?? "Blythe"
        let trimmedHouseholdName = trimmedNonEmpty(householdName) ?? "\(trimmedBabyName)'s household"
        let formattedBirthDate = birthDate.map { Self.formatCalendarDateISO($0, timeZone: TimeZone.current) }

        do {
            let createdHousehold = try await performAuthorized { token in
                try await apiClient.createHousehold(
                    name: trimmedHouseholdName,
                    accessToken: token
                )
            }
            let createdProfile = try await performAuthorized { token in
                try await apiClient.createProfile(
                    CreateProfileRequest(
                        householdId: createdHousehold.id,
                        displayName: trimmedBabyName,
                        birthDate: formattedBirthDate,
                        defaultTimezone: TimeZone.current.identifier,
                        scheduleConfig: ScheduleConfig()
                    ),
                    accessToken: token
                )
            }

            household = createdHousehold
            profile = createdProfile
            events = []
            scannedSheets = []
            activeNapStart = nil
            activeNapEventId = nil
            activeNursing = nil
            activePump = nil
            outbox = []
            serverWatermark = nil
            lastPushWatermark = nil
            needsForegroundPullBeforeLiveAction = false
            pendingJoinRequest = nil
            isDemoPreview = false
            hasCompletedHouseholdSetup = true
            sessionStage = .ready
            lastSyncError = nil
            now = Date()
            clockOffset = 0
            syncStatus = .synced(now)
            persistState()

            startRealtimeSync()
            showToast("Household created", undo: nil)
        } catch {
            lastSyncError = error.localizedDescription
            throw error
        }
    }

    /// Restores and resumes a live backend session on app launch or return to foreground.
    public func resumeLiveSession() async {
        refreshWallClockIfLive()
        if isLiveSession {
            needsForegroundPullBeforeLiveAction = true
        }
        if let existingTask = inFlightResumeTask {
            await existingTask.value
            return
        }

        let token = UUID()
        inFlightResumeToken = token
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.inFlightResumeToken == token {
                    self.inFlightResumeTask = nil
                    self.inFlightResumeToken = nil
                }
            }
            await self.performResumeLiveSession()
        }
        inFlightResumeTask = task
        await task.value
    }

    private func performResumeLiveSession() async {
        refreshWallClockIfLive()
        guard let apiClient, !isDemoPreview else { return }

        if accessToken == nil && refreshToken == nil, let stored = tokenStore.load() {
            accessToken = stored.accessToken
            refreshToken = stored.refreshToken
            isSignedInWithApple = true
            if sessionStage == .signedOut {
                if hasCompletedHouseholdSetup {
                    sessionStage = .ready
                } else if pendingJoinRequest?.status == .pending {
                    sessionStage = .awaitingApproval
                } else {
                    sessionStage = .needsHouseholdSetup
                }
            }
        }

        guard isSignedInWithApple, !isDemoPreview, (accessToken != nil || refreshToken != nil) else { return }
        needsForegroundPullBeforeLiveAction = true

        if sessionStage == .needsHouseholdSetup || sessionStage == .awaitingApproval {
            let wasAwaitingApproval = (sessionStage == .awaitingApproval)
            do {
                let me = try await performAuthorized { token in
                    try await apiClient.fetchMe(accessToken: token)
                }
                currentUserId = me.user.id
                if let serverEmail = trimmedNonEmpty(me.user.primaryEmail) {
                    authEmail = serverEmail
                }
                if let serverName = trimmedNonEmpty(me.user.displayName) {
                    displayName = serverName
                }

                guard !me.households.isEmpty else {
                    let requests: [HouseholdJoinRequestDTO]
                    if let embedded = me.pendingJoinRequests {
                        requests = embedded
                    } else if wasAwaitingApproval {
                        requests = try await performAuthorized { token in
                            try await apiClient.listMyJoinRequests(accessToken: token)
                        }
                    } else {
                        requests = (try? await performAuthorized { token in
                            try await apiClient.listMyJoinRequests(accessToken: token)
                        }) ?? []
                    }

                    if let pending = requests.first(where: { $0.status == .pending }) {
                        pendingJoinRequest = pending
                        hasCompletedHouseholdSetup = false
                        sessionStage = .awaitingApproval
                        syncStatus = .localOnly
                        persistState()
                        return
                    }

                    let latestRequest = Self.resolveTrackedJoinRequest(
                        currentId: pendingJoinRequest?.id,
                        from: requests
                    )
                    pendingJoinRequest = nil
                    hasCompletedHouseholdSetup = false
                    sessionStage = .needsHouseholdSetup
                    syncStatus = .localOnly
                    persistState()
                    if wasAwaitingApproval && latestRequest?.status == .declined {
                        showToast("Join request was declined", undo: nil)
                    }
                    return
                }

                let profiles = try await performAuthorized { token in
                    try await apiClient.listProfiles(accessToken: token)
                }
                let chosenHousehold: HouseholdDTO
                if let targetHouseholdId = pendingJoinRequest?.householdId,
                   let requestedHousehold = me.households.first(where: { $0.id == targetHouseholdId })
                {
                    chosenHousehold = requestedHousehold
                } else {
                    chosenHousehold = Self.selectPreferredHousehold(from: me.households, profiles: profiles)
                        ?? me.households[0]
                }
                household = chosenHousehold

                if let matchedProfile = profiles.first(where: { $0.householdId == chosenHousehold.id && $0.deletedAt == nil }) {
                    profile = matchedProfile
                } else if wasAwaitingApproval, let fallbackProfile = profiles.first(where: { $0.deletedAt == nil }) {
                    profile = fallbackProfile
                } else {
                    profile = try await performAuthorized { token in
                        try await apiClient.createProfile(
                            CreateProfileRequest(
                                householdId: chosenHousehold.id,
                                displayName: "Blythe",
                                defaultTimezone: TimeZone.current.identifier,
                                scheduleConfig: ScheduleConfig()
                            ),
                            accessToken: token
                        )
                    }
                }

                events = []
                scannedSheets = []
                activeNapStart = nil
                activeNapEventId = nil
                activeNursing = nil
                activePump = nil
                outbox = []
                serverWatermark = nil
                lastPushWatermark = nil
                pendingJoinRequest = nil
                hasCompletedHouseholdSetup = true
                sessionStage = .ready
                refreshWallClockIfLive()
                lastSyncError = nil
                persistState()

                await pullFromServer()
                startRealtimeSync()
                await flushOutbox()
                if wasAwaitingApproval {
                    showToast("Joined \(chosenHousehold.name)", undo: nil)
                }
            } catch BackendAPIError.unauthorized {
                // `performAuthorized` already signed out cleanly on refresh failure.
                return
            } catch {
                lastSyncError = error.localizedDescription
            }
            return
        }

        guard sessionStage == .ready else { return }

        refreshWallClockIfLive()
        needsForegroundPullBeforeLiveAction = true
        syncStatus = .syncing

        // 1. Pull latest household events FIRST (1 fast round-trip, unblocked by fetchMe/listProfiles)
        //    so waking up after overnight sleep sees partner changes immediately.
        await pullFromServer()
        guard isSignedInWithApple && !isDemoPreview && sessionStage == .ready else { return }

        // 2. Start realtime SSE stream right away.
        startRealtimeSync()

        // 3. Flush any pending local outbox edits.
        await flushOutbox()
        guard isSignedInWithApple && !isDemoPreview && sessionStage == .ready else { return }

        // 4. Refresh household membership, invites, and profile metadata without blocking initial event sync.
        do {
            let me = try await performAuthorized { token in
                try await apiClient.fetchMe(accessToken: token)
            }
            guard isSignedInWithApple && !isDemoPreview && sessionStage == .ready else { return }

            currentUserId = me.user.id
            if let serverEmail = trimmedNonEmpty(me.user.primaryEmail) {
                authEmail = serverEmail
            }
            if let serverName = trimmedNonEmpty(me.user.displayName) {
                displayName = serverName
            }

            guard !me.households.isEmpty else {
                stopRealtimeSync()
                activeNapStart = nil
                activeNapEventId = nil
                activeNursing = nil
                activePump = nil
                lastPushWatermark = nil
                needsForegroundPullBeforeLiveAction = false
                hasCompletedHouseholdSetup = false
                if let pending = me.pendingJoinRequests?.first(where: { $0.status == .pending }) {
                    pendingJoinRequest = pending
                    sessionStage = .awaitingApproval
                } else {
                    pendingJoinRequest = nil
                    sessionStage = .needsHouseholdSetup
                }
                syncStatus = .localOnly
                persistState()
                return
            }

            let profiles = try await performAuthorized { token in
                try await apiClient.listProfiles(accessToken: token)
            }
            guard isSignedInWithApple && !isDemoPreview && sessionStage == .ready else { return }

            if let matchingHousehold = me.households.first(where: { $0.id == self.household.id }) {
                household = matchingHousehold
            } else if let chosenHousehold = Self.selectPreferredHousehold(from: me.households, profiles: profiles) {
                household = chosenHousehold
                activeNapStart = nil
                activeNapEventId = nil
                activePump = nil
                lastPushWatermark = nil
            }

            var switchedProfile = false
            if let sameProfile = profiles.first(where: {
                $0.id == self.profile.id && $0.householdId == self.household.id && $0.deletedAt == nil
            }) {
                if sameProfile.updatedAt >= profile.updatedAt {
                    profile = sameProfile
                }
            } else if let householdProfile = profiles.first(where: { $0.householdId == self.household.id && $0.deletedAt == nil }) {
                let wasDifferentProfile = (profile.id != householdProfile.id)
                profile = householdProfile
                if wasDifferentProfile {
                    events = []
                    scannedSheets = []
                    activeNapStart = nil
                    activeNapEventId = nil
                    activeNursing = nil
                    activePump = nil
                    serverWatermark = nil
                    lastPushWatermark = nil
                    switchedProfile = true
                }
            } else {
                let wasDemoProfile = (profile.id == SampleSeedData.profileId)
                profile = try await performAuthorized { token in
                    try await apiClient.createProfile(
                        CreateProfileRequest(
                            householdId: self.household.id,
                            displayName: "Blythe",
                            defaultTimezone: TimeZone.current.identifier,
                            scheduleConfig: ScheduleConfig()
                        ),
                        accessToken: token
                    )
                }
                if wasDemoProfile {
                    events = []
                    scannedSheets = []
                    activeNapStart = nil
                    activeNapEventId = nil
                    activeNursing = nil
                    activePump = nil
                    serverWatermark = nil
                    lastPushWatermark = nil
                    switchedProfile = true
                }
            }

            pendingJoinRequest = nil
            hasCompletedHouseholdSetup = true
            sessionStage = .ready
            persistState()

            if switchedProfile {
                await pullFromServer()
            }
        } catch BackendAPIError.unauthorized {
            // `performAuthorized` already signed out cleanly on refresh failure.
            return
        } catch {
            // Offline or transient failure: pulled events & SSE remain intact.
            lastSyncError = error.localizedDescription
        }
    }

    /// Alias for `resumeLiveSession()` used on initial app launch.
    public func bootstrapSessionOnLaunch() async {
        await resumeLiveSession()
    }

    /// Polls `GET /v1/auth/me` (and `GET /v1/households/join-requests/mine` when still awaiting approval)
    /// to transition cleanly into `.ready` once approved or back to `.needsHouseholdSetup` if declined.
    public func checkJoinApprovalStatusAsync() async {
        guard let apiClient, !isDemoPreview, (accessToken != nil || refreshToken != nil) else { return }

        do {
            let me = try await performAuthorized { token in
                try await apiClient.fetchMe(accessToken: token)
            }
            currentUserId = me.user.id
            if let serverEmail = trimmedNonEmpty(me.user.primaryEmail) {
                authEmail = serverEmail
            }
            if let serverName = trimmedNonEmpty(me.user.displayName) {
                displayName = serverName
            }

            let approvedHousehold: HouseholdDTO? = {
                if let targetHouseholdId = pendingJoinRequest?.householdId,
                   let matched = me.households.first(where: { $0.id == targetHouseholdId })
                {
                    return matched
                }
                if sessionStage != .ready, let first = me.households.first {
                    return first
                }
                return nil
            }()

            if let approvedHousehold {
                let profiles = try await performAuthorized { token in
                    try await apiClient.listProfiles(accessToken: token)
                }
                let chosen: HouseholdDTO
                if pendingJoinRequest?.householdId == approvedHousehold.id {
                    chosen = approvedHousehold
                } else {
                    chosen = Self.selectPreferredHousehold(from: me.households, profiles: profiles)
                        ?? approvedHousehold
                }
                try await adoptJoinedHousehold(chosen, prefetchedProfiles: profiles)
                return
            }

            let myRequests = try await performAuthorized { token in
                try await apiClient.listMyJoinRequests(accessToken: token)
            }
            if let activePending = myRequests
                .sorted(by: { $0.createdAt > $1.createdAt })
                .first(where: { $0.status == .pending })
            {
                pendingJoinRequest = activePending
                if sessionStage != .ready {
                    hasCompletedHouseholdSetup = false
                    sessionStage = .awaitingApproval
                }
                lastSyncError = nil
                persistState()
                return
            }

            let latest = Self.resolveTrackedJoinRequest(currentId: pendingJoinRequest?.id, from: myRequests)
            if latest?.status == .declined {
                pendingJoinRequest = nil
                if sessionStage != .ready {
                    hasCompletedHouseholdSetup = false
                    sessionStage = .needsHouseholdSetup
                }
                lastSyncError = nil
                persistState()
                showToast("Join request was declined", undo: nil)
            }
        } catch BackendAPIError.unauthorized {
            return
        } catch {
            lastSyncError = error.localizedDescription
        }
    }

    /// Returns from `.awaitingApproval` back to `.needsHouseholdSetup` locally so the user can enter a different code or start a household.
    public func cancelPendingJoinRequestLocally() {
        pendingJoinRequest = nil
        if sessionStage == .awaitingApproval {
            hasCompletedHouseholdSetup = false
            sessionStage = .needsHouseholdSetup
        }
        persistState()
    }

    /// Joins an existing household using a single-use 8-character (`XXXX-XXXX`) or legacy 6-digit invite code.
    /// Transitions immediately to `.ready` when approved, or to `.awaitingApproval` when owner approval is required.
    public func joinHouseholdAsync(inviteCode: String, displayName: String? = nil) async throws {
        guard let apiClient else {
            throw BackendAPIError.networkError("Backend client is not configured.")
        }

        let cleanedCode = inviteCode
            .filter { !$0.isWhitespace && $0 != "-" }
            .uppercased()
        guard !cleanedCode.isEmpty else {
            throw BackendAPIError.httpError(statusCode: 400, message: "Invite code is required.")
        }

        let request = JoinHouseholdRequest(
            inviteCode: cleanedCode,
            displayName: trimmedNonEmpty(displayName) ?? self.displayName
        )
        let response = try await performAuthorized { token in
            try await apiClient.joinHousehold(request, accessToken: token)
        }

        switch response.status {
        case .approved:
            guard let joined = response.household else {
                throw BackendAPIError.invalidResponse
            }
            try await adoptJoinedHousehold(joined)

        case .pending:
            guard let req = response.joinRequest else {
                throw BackendAPIError.invalidResponse
            }
            pendingJoinRequest = req
            if sessionStage != .ready {
                hasCompletedHouseholdSetup = false
                sessionStage = .awaitingApproval
            }
            lastSyncError = nil
            persistState()
            showToast("Request sent · waiting for approval", undo: nil)

        case .declined:
            pendingJoinRequest = nil
            if sessionStage == .awaitingApproval {
                hasCompletedHouseholdSetup = false
                sessionStage = .needsHouseholdSetup
            }
            persistState()
            showToast("Join request was declined", undo: nil)
        }
    }

    /// Creates a new single-use household invite code (`POST /v1/households/:id/invites`).
    @discardableResult
    public func createHouseholdInviteAsync(
        label: String? = nil,
        role: HouseholdRole = .member,
        ttlHours: Int = 24
    ) async throws -> HouseholdInviteDTO {
        let trimmedLabel = trimmedNonEmpty(label)
        if hasLiveSession, let apiClient {
            let request = CreateHouseholdInviteRequest(
                label: trimmedLabel,
                role: role,
                ttlHours: ttlHours
            )
            let invite = try await performAuthorized { token in
                try await apiClient.createHouseholdInvite(
                    householdId: self.household.id,
                    request,
                    accessToken: token
                )
            }
            var invites = household.activeInvites ?? []
            invites.removeAll { $0.id == invite.id }
            invites.insert(invite, at: 0)
            household.activeInvites = invites
            lastSyncError = nil
            persistState()
            let formatted = FormattingHelpers.formatInviteCode(invite.code)
            showToast("Invite created · \(formatted)", undo: nil)
            return invite
        }

        guard isDemoPreview || apiClient == nil else {
            throw BackendAPIError.unauthorized
        }

        let localInvite = HouseholdInviteDTO(
            householdId: household.id,
            code: Self.generateLocalInviteCode(),
            label: trimmedLabel,
            role: role,
            createdBy: currentUserId,
            createdAt: now,
            expiresAt: now.addingTimeInterval(TimeInterval(max(1, ttlHours) * 3600))
        )
        var invites = household.activeInvites ?? []
        invites.insert(localInvite, at: 0)
        household.activeInvites = invites
        persistState()
        let formatted = FormattingHelpers.formatInviteCode(localInvite.code)
        showToast("Invite created · \(formatted)", undo: nil)
        return localInvite
    }

    /// Revokes an active single-use household invite (`DELETE /v1/households/:id/invites/:inviteId`).
    public func revokeHouseholdInviteAsync(inviteId: UUID) async throws {
        if hasLiveSession, let apiClient {
            let updated = try await performAuthorized { token in
                try await apiClient.revokeHouseholdInvite(
                    householdId: self.household.id,
                    inviteId: inviteId,
                    accessToken: token
                )
            }
            household = updated
            lastSyncError = nil
            persistState()
            showToast("Invite revoked", undo: nil)
            return
        }

        guard isDemoPreview || apiClient == nil else {
            throw BackendAPIError.unauthorized
        }

        household.activeInvites?.removeAll { $0.id == inviteId }
        persistState()
        showToast("Invite revoked", undo: nil)
    }

    /// Approves a pending join request as household owner (`POST /v1/households/:id/join-requests/:requestId/approve`).
    public func approveJoinRequestAsync(requestId: UUID) async throws {
        let requesterName = household.pendingJoinRequests?.first(where: { $0.id == requestId })?.displayName

        if hasLiveSession, let apiClient {
            let updated = try await performAuthorized { token in
                try await apiClient.approveJoinRequest(
                    householdId: self.household.id,
                    requestId: requestId,
                    accessToken: token
                )
            }
            household = updated
            lastSyncError = nil
            persistState()
            if let requesterName = trimmedNonEmpty(requesterName) {
                showToast("\(requesterName) joined the household", undo: nil)
            } else {
                showToast("Request approved", undo: nil)
            }
            return
        }

        guard isDemoPreview || apiClient == nil else {
            throw BackendAPIError.unauthorized
        }

        if let request = household.pendingJoinRequests?.first(where: { $0.id == requestId }) {
            var members = household.members ?? []
            if !members.contains(where: { $0.userId == request.userId }) {
                members.append(
                    HouseholdMemberDTO(
                        householdId: household.id,
                        userId: request.userId,
                        role: request.requestedRole,
                        displayName: request.displayName
                    )
                )
            }
            household.members = members
        }
        household.pendingJoinRequests?.removeAll { $0.id == requestId }
        persistState()
        if let requesterName = trimmedNonEmpty(requesterName) {
            showToast("\(requesterName) joined the household", undo: nil)
        } else {
            showToast("Request approved", undo: nil)
        }
    }

    /// Declines a pending join request as household owner (`POST /v1/households/:id/join-requests/:requestId/decline`).
    public func declineJoinRequestAsync(requestId: UUID) async throws {
        if hasLiveSession, let apiClient {
            let updated = try await performAuthorized { token in
                try await apiClient.declineJoinRequest(
                    householdId: self.household.id,
                    requestId: requestId,
                    accessToken: token
                )
            }
            household = updated
            lastSyncError = nil
            persistState()
            showToast("Request declined", undo: nil)
            return
        }

        guard isDemoPreview || apiClient == nil else {
            throw BackendAPIError.unauthorized
        }

        household.pendingJoinRequests?.removeAll { $0.id == requestId }
        persistState()
        showToast("Request declined", undo: nil)
    }

    /// Removes a non-owner member from the active household (`DELETE /v1/households/:id/members/:userId`).
    public func removeHouseholdMemberAsync(userId: UUID) async throws {
        if hasLiveSession, let apiClient {
            let updated = try await performAuthorized { token in
                try await apiClient.removeHouseholdMember(
                    householdId: self.household.id,
                    userId: userId,
                    accessToken: token
                )
            }
            household = updated
            lastSyncError = nil
            persistState()
            showToast("Member removed", undo: nil)
            return
        }

        guard isDemoPreview || apiClient == nil else {
            throw BackendAPIError.unauthorized
        }

        household.members?.removeAll { $0.userId == userId }
        persistState()
        showToast("Member removed", undo: nil)
    }

    /// Refreshes the active household (`GET /v1/households`) to pick up new active invites, join requests, and members.
    public func refreshHouseholdAsync() async {
        guard hasLiveSession, let apiClient else { return }

        do {
            let households = try await performAuthorized { token in
                try await apiClient.listHouseholds(accessToken: token)
            }
            if let updated = households.first(where: { $0.id == self.household.id }) {
                household = updated
                lastSyncError = nil
                persistState()
            } else if let first = households.first, sessionStage == .ready {
                household = first
                activeNapStart = nil
                activeNapEventId = nil
                activePump = nil
                lastPushWatermark = nil
                lastSyncError = nil
                persistState()
            } else if households.isEmpty && sessionStage == .ready {
                stopRealtimeSync()
                activeNapStart = nil
                activeNapEventId = nil
                activePump = nil
                lastPushWatermark = nil
                needsForegroundPullBeforeLiveAction = false
                pendingJoinRequest = nil
                hasCompletedHouseholdSetup = false
                sessionStage = .needsHouseholdSetup
                syncStatus = .localOnly
                persistState()
            }
        } catch BackendAPIError.unauthorized {
            return
        } catch {
            lastSyncError = error.localizedDescription
        }
    }

    private func adoptJoinedHousehold(
        _ joined: HouseholdDTO,
        prefetchedProfiles: [ProfileDTO]? = nil
    ) async throws {
        guard let apiClient else {
            throw BackendAPIError.networkError("Backend client is not configured.")
        }
        household = joined

        let profiles: [ProfileDTO]
        if let prefetchedProfiles {
            profiles = prefetchedProfiles
        } else {
            profiles = try await performAuthorized { token in
                try await apiClient.listProfiles(accessToken: token)
            }
        }
        if let matchedProfile = profiles.first(where: { $0.householdId == joined.id && $0.deletedAt == nil }) {
            profile = matchedProfile
        } else if let fallbackProfile = profiles.first(where: { $0.deletedAt == nil }) {
            profile = fallbackProfile
        }

        events = []
        scannedSheets = []
        activeNapStart = nil
        activeNapEventId = nil
        activeNursing = nil
        activePump = nil
        outbox = []
        serverWatermark = nil
        lastPushWatermark = nil
        needsForegroundPullBeforeLiveAction = false
        pendingJoinRequest = nil
        isDemoPreview = false
        hasCompletedHouseholdSetup = true
        sessionStage = .ready
        lastSyncError = nil
        persistState()

        await pullFromServer()
        startRealtimeSync()
        showToast("Joined \(joined.name)", undo: nil)
    }

    /// Updates the baby profile's display name and optional birth date locally and persists via `PATCH /v1/profiles/:id`
    /// when signed in (with durable profile outbox fallback if offline).
    public func updateBabyProfileAsync(
        displayName: String,
        birthDate: Date?
    ) async throws {
        guard let trimmedName = trimmedNonEmpty(displayName) else {
            throw BackendAPIError.httpError(statusCode: 400, message: "Baby name is required.")
        }

        let formattedBirthDate = birthDate.map { Self.formatCalendarDateISO($0, timeZone: TimeZone.current) }
        profile.displayName = trimmedName
        profile.birthDate = formattedBirthDate
        profile.updatedAt = now
        persistState()

        if hasLiveSession, let apiClient {
            let request = UpdateProfileRequest(
                displayName: trimmedName,
                birthDate: formattedBirthDate
            )
            do {
                let updated = try await performAuthorized { token in
                    try await apiClient.updateProfile(
                        profileId: self.profile.id,
                        request: request,
                        accessToken: token
                    )
                }
                profile = updated
                lastSyncError = nil
                persistState()
            } catch BackendAPIError.unauthorized {
                lastSyncError = "Session expired. Sign in again."
                persistState()
                throw BackendAPIError.unauthorized
            } catch {
                // Offline fallback: enqueue profile upsert into durable outbox so it syncs when back online.
                enqueueProfileOutbox(profile)
                lastSyncError = error.localizedDescription
                if isSignedInWithApple {
                    syncStatus = .offline(pendingCount: outbox.count)
                }
                persistState()
            }
        }

        showToast("Profile updated", undo: nil)
    }

    /// Explicitly enters local interactive demo preview mode without touching Keychain auth tokens.
    public func enterDemoPreview() {
        stopRealtimeSync()
        inFlightPullTask?.cancel()
        inFlightPullTask = nil
        inFlightPullToken = nil
        inFlightResumeTask?.cancel()
        inFlightResumeTask = nil
        inFlightResumeToken = nil
        needsFollowUpPull = false
        needsForegroundPullBeforeLiveAction = false
        let demo = SampleSeedData.makeDemoState(referenceDate: SampleSeedData.defaultReferenceDate)
        profile = demo.profile
        household = demo.household
        currentUserId = demo.currentUserId
        events = demo.events
        activeNapStart = nil
        activeNapEventId = nil
        activeNursing = nil
        activePump = nil
        scannedSheets = demo.pendingScans
        outbox = []
        serverWatermark = nil
        lastPushWatermark = nil
        preferredUnit = demo.preferredUnit
        authEmail = demo.authEmail
        displayName = demo.displayName
        isDemoPreview = true
        hasCompletedHouseholdSetup = false
        pendingJoinRequest = nil
        sessionStage = .ready
        syncStatus = .localOnly
        lastSyncError = nil
        now = SampleSeedData.defaultReferenceDate
        clockOffset = now.timeIntervalSince(Date())
        dismissToast()
    }

    /// Exits interactive demo preview mode and resets to a clean signed-out blank state.
    public func exitDemoPreview() {
        stopRealtimeSync()
        inFlightPullTask?.cancel()
        inFlightPullTask = nil
        inFlightPullToken = nil
        inFlightResumeTask?.cancel()
        inFlightResumeTask = nil
        inFlightResumeToken = nil
        needsFollowUpPull = false
        needsForegroundPullBeforeLiveAction = false
        let currentNow = Date()
        let blank = SampleSeedData.makeBlankState(referenceDate: currentNow)
        profile = blank.profile
        household = blank.household
        currentUserId = blank.currentUserId
        events = []
        activeNapStart = nil
        activeNapEventId = nil
        activeNursing = nil
        activePump = nil
        scannedSheets = []
        outbox = []
        serverWatermark = nil
        lastPushWatermark = nil
        pendingJoinRequest = nil
        authEmail = nil
        displayName = nil
        isSignedInWithApple = false
        isDemoPreview = false
        hasCompletedHouseholdSetup = false
        sessionStage = .signedOut
        syncStatus = .localOnly
        lastSyncError = nil
        now = currentNow
        clockOffset = 0
        dismissToast()
        persistState()
    }

    /// Rotates the active household's 6-digit invite code via `POST /v1/households/:id/invite` when signed in,
    /// falling back to local generation in offline demo mode.
    public func rotateInviteCodeAsync() async {
        if hasLiveSession, let apiClient {
            do {
                let updated = try await performAuthorized { token in
                    try await apiClient.rotateInviteCode(householdId: self.household.id, accessToken: token)
                }
                household = updated
                lastSyncError = nil
                persistState()
                showToast("Invite code updated · \(formattedInviteCode)", undo: nil)
                return
            } catch {
                lastSyncError = error.localizedDescription
                showToast("Could not update invite code", undo: nil)
                return
            }
        }

        let newCode = String(format: "%06d", Int.random(in: 100_000 ... 999_999))
        household.inviteCode = newCode
        persistState()
        showToast("Invite code updated · \(formattedInviteCode)", undo: nil)
    }

    /// Revokes the current device session on the backend (best-effort if offline), clears Keychain tokens, and resets to clean signed-out state.
    public func signOutOnThisDeviceAsync() async {
        let currentAccess = accessToken
        let currentRefresh = refreshToken
        let deviceId = tokenStore.loadOrCreateDeviceId()

        stopRealtimeSync()
        inFlightPullTask?.cancel()
        inFlightPullTask = nil
        inFlightPullToken = nil
        inFlightResumeTask?.cancel()
        inFlightResumeTask = nil
        inFlightResumeToken = nil
        needsFollowUpPull = false
        needsForegroundPullBeforeLiveAction = false
        inFlightRefreshTask?.cancel()
        inFlightRefreshTask = nil

        if let apiClient, (currentRefresh != nil || currentAccess != nil) {
            try? await apiClient.logout(
                LogoutRequest(refreshToken: currentRefresh, deviceId: deviceId, revokeAllDevices: false),
                accessToken: currentAccess
            )
        }

        try? tokenStore.clear()
        try? storage.clear()
        accessToken = nil
        refreshToken = nil

        let currentNow = Date()
        let blank = SampleSeedData.makeBlankState(referenceDate: currentNow)
        profile = blank.profile
        household = blank.household
        currentUserId = blank.currentUserId
        events = []
        activeNapStart = nil
        activeNapEventId = nil
        activeNursing = nil
        activePump = nil
        scannedSheets = []
        outbox = []
        serverWatermark = nil
        lastPushWatermark = nil
        pendingJoinRequest = nil
        isSignedInWithApple = false
        isDemoPreview = false
        hasCompletedHouseholdSetup = false
        sessionStage = .signedOut
        authEmail = nil
        displayName = nil
        syncStatus = .localOnly
        lastSyncError = nil
        now = currentNow
        clockOffset = 0
        pumpNotificationSettings = PumpNotificationSettings()
        notificationSyncTask?.cancel()
        notificationSyncTask = nil
        await notificationScheduler.cancelAll()
        persistState()
        showToast("Signed out on this device", undo: nil)
    }

    /// Permanently deletes the account via `DELETE /v1/account` (triggering Apple `.p8` token revocation server-side),
    /// clears Keychain tokens, stops SSE, and wipes local state.
    public func deleteAccountAsync() async throws {
        if hasLiveSession, let apiClient {
            try await performAuthorized { token in
                try await apiClient.deleteAccount(accessToken: token)
            }
        }

        stopRealtimeSync()
        inFlightPullTask?.cancel()
        inFlightPullTask = nil
        inFlightPullToken = nil
        inFlightResumeTask?.cancel()
        inFlightResumeTask = nil
        inFlightResumeToken = nil
        needsFollowUpPull = false
        needsForegroundPullBeforeLiveAction = false
        inFlightRefreshTask?.cancel()
        inFlightRefreshTask = nil
        try? tokenStore.clear()
        try? storage.clear()

        let currentNow = Date()
        let blank = SampleSeedData.makeBlankState(referenceDate: currentNow)
        accessToken = nil
        refreshToken = nil
        profile = blank.profile
        household = blank.household
        currentUserId = blank.currentUserId
        isSignedInWithApple = false
        isDemoPreview = false
        hasCompletedHouseholdSetup = false
        sessionStage = .signedOut
        pendingJoinRequest = nil
        authEmail = nil
        displayName = nil
        events = []
        scannedSheets = []
        activeNapStart = nil
        activeNapEventId = nil
        activeNursing = nil
        activePump = nil
        outbox = []
        serverWatermark = nil
        lastPushWatermark = nil
        syncStatus = .localOnly
        lastSyncError = nil
        now = currentNow
        clockOffset = 0
        pumpNotificationSettings = PumpNotificationSettings()
        notificationSyncTask?.cancel()
        notificationSyncTask = nil
        await notificationScheduler.cancelAll()
        persistState()
        showToast("Account deleted", undo: nil)
    }

    /// Checks live backend health via `GET /health` for Settings diagnostics.
    public func checkBackendHealth() async -> BackendHealthResponse? {
        guard let apiClient else { return nil }
        return try? await apiClient.fetchHealth()
    }

    // MARK: - Pump Reminders & Local Notifications

    /// Timestamp of the latest completed pump session (`endedAt ?? startedAt`), ignoring open live pump timers.
    public var lastCompletedPumpAt: Date? {
        activeEvents
            .filter { $0.eventType == .pump && !$0.isOpenLiveTimer }
            .map { $0.endedAt ?? $0.startedAt }
            .max()
    }

    /// Planned next local reminder date after `lastCompletedPumpAt`, honoring quiet hours and suppressing while pumping.
    public var nextScheduledPumpReminderDate: Date? {
        PumpNotificationPlanner.nextReminderDate(
            lastCompletedPumpAt: lastCompletedPumpAt,
            activePump: activePump,
            settings: pumpNotificationSettings,
            now: now,
            calendar: profileCalendar
        )
    }

    /// Planned local alert date when an active, running pump timer hits `pumpNotificationSettings.timerAlertMinutes`.
    public var nextScheduledPumpTimerAlertDate: Date? {
        PumpNotificationPlanner.nextTimerAlertDate(
            activePump: activePump,
            settings: pumpNotificationSettings,
            now: now
        )
    }

    public func refreshPumpNotificationAuthorization() async {
        pumpNotificationAuthStatus = await notificationScheduler.authorizationStatus()
    }

    public func updatePumpNotificationSettings(_ updated: PumpNotificationSettings) async {
        var next = updated
        if next.isEnabled && !pumpNotificationSettings.isEnabled {
            let granted = await notificationScheduler.requestAuthorization()
            pumpNotificationAuthStatus = await notificationScheduler.authorizationStatus()
            if !granted {
                next.isEnabled = false
            }
        } else {
            pumpNotificationAuthStatus = await notificationScheduler.authorizationStatus()
        }

        pumpNotificationSettings = next
        persistState()
        await syncPumpNotificationsAsync()
    }

    public func syncPumpNotificationsAsync() async {
        guard pumpNotificationSettings.isEnabled else {
            await notificationScheduler.cancelAll()
            return
        }
        await notificationScheduler.syncNotifications(
            nextReminderDate: nextScheduledPumpReminderDate,
            timerAlertDate: nextScheduledPumpTimerAlertDate,
            timerAlertMinutes: pumpNotificationSettings.timerAlertMinutes,
            childName: profile.displayName
        )
    }

    public func reschedulePumpNotifications() {
        notificationSyncTask?.cancel()
        notificationSyncTask = Task { [weak self] in
            guard let self else { return }
            await self.syncPumpNotificationsAsync()
        }
    }

    // MARK: - Settings & Preferences

    public func updateScheduleConfig(_ config: ScheduleConfig) {
        let previous = profile.scheduleConfig
        profile.scheduleConfig = config
        profile.updatedAt = now
        enqueueProfileOutbox(profile)
        persistState()
        triggerBackgroundFlush()

        showToast("Nap schedule updated") { [weak self] in
            guard let self else { return }
            self.profile.scheduleConfig = previous
            self.profile.updatedAt = self.now
            self.enqueueProfileOutbox(self.profile)
            self.persistState()
            self.triggerBackgroundFlush()
        }
    }

    public func setPreferredUnit(_ unit: VolumeUnit) {
        guard preferredUnit != unit else { return }
        preferredUnit = unit
        persistState()
    }

    public func toggleTheme() {
        colorModePreference = (colorModePreference == .night) ? .day : .night
        persistState()
    }

    public func setColorMode(_ mode: AppColorModePreference) {
        guard colorModePreference != mode else { return }
        colorModePreference = mode
        persistState()
    }

    public func setPostureOverride(_ override: PosturePreviewOverride) {
        #if DEBUG
        postureOverride = override
        #else
        postureOverride = .automatic
        #endif
    }

    public func signOutOnThisDevice() {
        stopRealtimeSync()
        inFlightPullTask?.cancel()
        inFlightPullTask = nil
        inFlightPullToken = nil
        inFlightResumeTask?.cancel()
        inFlightResumeTask = nil
        inFlightResumeToken = nil
        needsFollowUpPull = false
        needsForegroundPullBeforeLiveAction = false
        inFlightRefreshTask?.cancel()
        inFlightRefreshTask = nil
        try? tokenStore.clear()
        try? storage.clear()
        accessToken = nil
        refreshToken = nil

        let currentNow = Date()
        let blank = SampleSeedData.makeBlankState(referenceDate: currentNow)
        profile = blank.profile
        household = blank.household
        currentUserId = blank.currentUserId
        events = []
        activeNapStart = nil
        activeNapEventId = nil
        activeNursing = nil
        activePump = nil
        scannedSheets = []
        outbox = []
        serverWatermark = nil
        lastPushWatermark = nil
        pendingJoinRequest = nil
        isSignedInWithApple = false
        isDemoPreview = false
        hasCompletedHouseholdSetup = false
        sessionStage = .signedOut
        authEmail = nil
        displayName = nil
        syncStatus = .localOnly
        lastSyncError = nil
        now = currentNow
        clockOffset = 0
        pumpNotificationSettings = PumpNotificationSettings()
        notificationSyncTask?.cancel()
        let scheduler = notificationScheduler
        notificationSyncTask = Task {
            await scheduler.cancelAll()
        }
        persistState()
        showToast("Signed out on this device", undo: nil)
    }

    public func signInWithAppleSession(_ session: AuthSessionResponse) {
        let deviceId = tokenStore.loadOrCreateDeviceId()
        saveSessionTokens(session, deviceId: deviceId)
        isSignedInWithApple = true
        isDemoPreview = false
        authEmail = session.user.primaryEmail
        displayName = session.user.displayName
        currentUserId = session.user.id
        if let firstHousehold = session.households.first {
            household = firstHousehold
            pendingJoinRequest = nil
            hasCompletedHouseholdSetup = true
            sessionStage = .ready
        } else if let pending = session.pendingJoinRequests?.first(where: { $0.status == .pending }) {
            pendingJoinRequest = pending
            hasCompletedHouseholdSetup = false
            sessionStage = .awaitingApproval
        } else {
            pendingJoinRequest = nil
            hasCompletedHouseholdSetup = false
            sessionStage = .needsHouseholdSetup
        }
        lastSyncError = nil
        persistState()
        triggerBackgroundFlush()
    }

    // MARK: - Toast & Undo

    public func undoLastToast() {
        refreshWallClockIfLive()
        let action = undoAction
        undoAction = nil
        dismissToast()
        action?()
    }

    public func dismissToast() {
        toastDismissTask?.cancel()
        toastDismissTask = nil
        toast = nil
    }

    public func showInfoToast(_ message: String) {
        showToast(message, undo: nil)
    }

    // MARK: - Sync Engine

    public func configureSync(accessToken: String?) {
        self.accessToken = accessToken
        if accessToken != nil && apiClient != nil {
            isSignedInWithApple = true
            triggerBackgroundFlush()
        } else {
            syncStatus = .localOnly
        }
    }

    public func flushOutbox() async {
        guard let apiClient,
              !isDemoPreview,
              sessionStage == .ready,
              (accessToken != nil || refreshToken != nil)
        else { return }

        if isFlushingOutbox {
            needsAnotherOutboxFlush = true
            hasExplicitFlushRequest = true
            await withCheckedContinuation { continuation in
                outboxFlushWaiters.append(continuation)
            }
            return
        }

        var hadAnyConflictRejection = false
        isFlushingOutbox = true
        defer {
            isFlushingOutbox = false
            needsAnotherOutboxFlush = false
            hasExplicitFlushRequest = false
            let waiters = outboxFlushWaiters
            outboxFlushWaiters.removeAll()
            for waiter in waiters {
                waiter.resume()
            }
        }

        while true {
            needsAnotherOutboxFlush = false
            hasExplicitFlushRequest = false
            guard !isDemoPreview,
                  sessionStage == .ready,
                  (accessToken != nil || refreshToken != nil)
            else { break }

            guard !outbox.isEmpty else {
                if let watermark = [serverWatermark, lastPushWatermark].compactMap({ $0 }).max() {
                    syncStatus = .synced(watermark)
                }
                break
            }

            let passResult = await performOutboxFlushPass(apiClient: apiClient)
            if passResult.hadConflictRejection {
                hadAnyConflictRejection = true
            }
            if outbox.isEmpty {
                break
            }
            if passResult.succeeded {
                if !needsAnotherOutboxFlush {
                    break
                }
            } else if !hasExplicitFlushRequest {
                break
            }
        }

        if hadAnyConflictRejection {
            Task { [weak self] in
                await self?.pullFromServer()
            }
        }
    }

    private func performOutboxFlushPass(
        apiClient: any BackendAPIProviding
    ) async -> (succeeded: Bool, hadConflictRejection: Bool) {
        syncStatus = .syncing

        let decoder = BlythesLifeJSONCoding.makeDecoder()
        var eventsById: [UUID: EventDTO] = [:]
        var profilesById: [UUID: ProfileDTO] = [:]
        var pushedEventOutboxIds: [UUID: Set<UUID>] = [:]
        var pushedProfileOutboxIds: [UUID: Set<UUID>] = [:]

        for item in outbox {
            switch item.entityKind {
            case .event:
                if let decoded = try? decoder.decode(EventDTO.self, from: item.payload) {
                    eventsById[decoded.id] = decoded
                    pushedEventOutboxIds[decoded.id, default: []].insert(item.id)
                }
            case .profile:
                if let decoded = try? decoder.decode(ProfileDTO.self, from: item.payload) {
                    profilesById[decoded.id] = decoded
                    pushedProfileOutboxIds[decoded.id, default: []].insert(item.id)
                }
            }
        }

        var sortedEvents = Array(eventsById.values).sorted { lhs, rhs in
            if lhs.updatedAt != rhs.updatedAt {
                return lhs.updatedAt < rhs.updatedAt
            }
            return lhs.id.uuidString < rhs.id.uuidString
        }

        // Monotonic millisecond tie-breaking: preserve distinct timestamps untouched when
        // strictly newer than both `serverWatermark` and `lastPushWatermark`, and bump
        // colliding or stale timestamps (including rapid taps queued while an earlier push
        // advanced `lastPushWatermark`) so both rounded epoch milliseconds and serialized
        // ISO-8601 fractional-second strings are strictly increasing on the wire.
        let monotonicFloorWatermark = [serverWatermark, lastPushWatermark].compactMap { $0 }.max()
        var adjustedEventsById: [UUID: EventDTO] = [:]
        var lastAssignedMs: Int64? = monotonicFloorWatermark.map(Self.epochMilliseconds)
        var lastFormattedISO: String? = monotonicFloorWatermark.map(BlythesLifeJSONCoding.formatISO8601)
        for idx in sortedEvents.indices {
            let currentDate = sortedEvents[idx].updatedAt
            let currentMs = Self.epochMilliseconds(currentDate)
            let currentISO = BlythesLifeJSONCoding.formatISO8601(currentDate)
            let collidesWithPrevious: Bool
            if let prevMs = lastAssignedMs, let prevISO = lastFormattedISO {
                collidesWithPrevious = (currentMs <= prevMs) || (currentISO <= prevISO)
            } else {
                collidesWithPrevious = false
            }

            if collidesWithPrevious, let prevMs = lastAssignedMs {
                let nextMs = max(prevMs + 1, currentMs + 1)
                // Add +0.25ms sub-millisecond cushion so binary64 truncation in Foundation's
                // ISO8601FormatStyle always lands on `nextMs` while `.rounded()` also equals `nextMs`.
                let adjustedDate = Date(timeIntervalSince1970: (Double(nextMs) + 0.25) / 1000.0)
                sortedEvents[idx].updatedAt = adjustedDate
                adjustedEventsById[sortedEvents[idx].id] = sortedEvents[idx]
                lastAssignedMs = nextMs
                lastFormattedISO = BlythesLifeJSONCoding.formatISO8601(adjustedDate)
            } else {
                lastAssignedMs = currentMs
                lastFormattedISO = currentISO
            }
        }

        if !adjustedEventsById.isEmpty {
            for idx in events.indices {
                if let adjusted = adjustedEventsById[events[idx].id] {
                    events[idx].updatedAt = adjusted.updatedAt
                }
            }
            let encoder = BlythesLifeJSONCoding.makeEncoder()
            for idx in outbox.indices where outbox[idx].entityKind == .event {
                if let adjusted = adjustedEventsById[outbox[idx].entityId],
                   let encoded = try? encoder.encode(adjusted)
                {
                    outbox[idx].payload = encoded
                }
            }
        }

        let profilesToPush = Array(profilesById.values)
        let chunkSize = Self.maxEventsPerSyncPush
        var eventChunks: [[EventDTO]] = []
        if sortedEvents.isEmpty {
            if !profilesToPush.isEmpty {
                eventChunks.append([])
            }
        } else {
            var start = 0
            while start < sortedEvents.count {
                let end = min(start + chunkSize, sortedEvents.count)
                eventChunks.append(Array(sortedEvents[start..<end]))
                start = end
            }
        }

        if eventChunks.isEmpty {
            let effectiveWatermark = [serverWatermark, lastPushWatermark].compactMap { $0 }.max() ?? now
            syncStatus = outbox.isEmpty ? .synced(effectiveWatermark) : .offline(pendingCount: outbox.count)
            return (true, false)
        }

        var hadConflictRejection = false
        for (chunkIndex, eventChunk) in eventChunks.enumerated() {
            let request = SyncPushRequest(
                events: eventChunk,
                profiles: (chunkIndex == 0 && !profilesToPush.isEmpty) ? profilesToPush : nil
            )

            do {
                let response = try await performAuthorized { token in
                    try await apiClient.syncPush(request, accessToken: token)
                }
                let acceptedEvents = Set(response.acceptedEventIds)
                let acceptedProfiles = Set(response.acceptedProfileIds)
                let rejectedIds = Set(response.rejected.map(\.id))
                if !rejectedIds.isEmpty {
                    hadConflictRejection = true
                }

                outbox.removeAll { item in
                    switch item.entityKind {
                    case .event:
                        let wasPushed = pushedEventOutboxIds[item.entityId]?.contains(item.id) ?? false
                        return wasPushed && (acceptedEvents.contains(item.entityId) || rejectedIds.contains(item.entityId))
                    case .profile:
                        let wasPushed = pushedProfileOutboxIds[item.entityId]?.contains(item.id) ?? false
                        return wasPushed && (acceptedProfiles.contains(item.entityId) || rejectedIds.contains(item.entityId))
                    }
                }
                // Never advance the pull cursor (`serverWatermark`) from a push response; doing so
                // would cause `GET /v1/sync/pull?since=serverWatermark` to leapfrog unpulled partner events.
                if let currentPushWatermark = lastPushWatermark {
                    lastPushWatermark = max(currentPushWatermark, response.serverWatermark)
                } else {
                    lastPushWatermark = response.serverWatermark
                }
                lastSyncError = nil
                persistState()
            } catch BackendAPIError.unauthorized {
                lastSyncError = "Session expired. Sign in again."
                persistState()
                return (false, hadConflictRejection)
            } catch {
                for idx in outbox.indices {
                    outbox[idx].retryCount += 1
                }
                lastSyncError = error.localizedDescription
                syncStatus = .offline(pendingCount: outbox.count)
                persistState()
                return (false, hadConflictRejection)
            }
        }

        let effectiveWatermark = [serverWatermark, lastPushWatermark].compactMap { $0 }.max() ?? now
        syncStatus = outbox.isEmpty
            ? .synced(effectiveWatermark)
            : .offline(pendingCount: outbox.count)
        return (true, hadConflictRejection)
    }

    private static func epochMilliseconds(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000.0).rounded())
    }

    public func pullFromServer() async {
        guard apiClient != nil,
              !isDemoPreview,
              sessionStage == .ready,
              (accessToken != nil || refreshToken != nil)
        else { return }

        if let existingTask = inFlightPullTask {
            needsFollowUpPull = true
            await existingTask.value
            return
        }

        let token = UUID()
        inFlightPullToken = token
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.inFlightPullToken == token {
                    self.inFlightPullTask = nil
                    self.inFlightPullToken = nil
                }
            }

            while !Task.isCancelled {
                self.needsFollowUpPull = false
                guard let apiClient = self.apiClient,
                      !self.isDemoPreview,
                      self.sessionStage == .ready,
                      (self.accessToken != nil || self.refreshToken != nil)
                else { break }

                let succeeded = await self.performPullFromServerPass(apiClient: apiClient)
                if succeeded {
                    self.needsForegroundPullBeforeLiveAction = false
                }
                if !succeeded || !self.needsFollowUpPull {
                    break
                }
            }
        }

        inFlightPullTask = task
        await task.value
    }

    private func performPullFromServerPass(apiClient: any BackendAPIProviding) async -> Bool {
        syncStatus = .syncing

        do {
            var pagesFetched = 0
            let maxPages = 50

            while pagesFetched < maxPages {
                let cursor = serverWatermark
                let response = try await performAuthorized { token in
                    try await apiClient.syncPull(since: cursor, limit: 500, accessToken: token)
                }
                guard isSignedInWithApple, !isDemoPreview, sessionStage == .ready else {
                    return false
                }
                pagesFetched += 1

                mergeRemoteEvents(response.events)
                if let updatedProfile = response.profiles.first(where: { $0.id == self.profile.id }),
                   updatedProfile.updatedAt >= profile.updatedAt
                {
                    profile = updatedProfile
                }

                let previousWatermark = serverWatermark
                if let previousWatermark {
                    serverWatermark = max(previousWatermark, response.serverWatermark)
                } else {
                    serverWatermark = response.serverWatermark
                }

                if !response.hasMore {
                    break
                }
                if response.events.isEmpty && response.profiles.isEmpty && previousWatermark == serverWatermark {
                    break
                }
            }

            reconcileActiveTimersFromEvents()
            lastSyncError = nil
            let effectiveWatermark = [serverWatermark, lastPushWatermark].compactMap { $0 }.max() ?? now
            syncStatus = outbox.isEmpty ? .synced(effectiveWatermark) : .offline(pendingCount: outbox.count)
            persistState()
            reschedulePumpNotifications()
            if !outbox.isEmpty {
                triggerBackgroundFlush()
            }
            return true
        } catch BackendAPIError.unauthorized {
            lastSyncError = "Session expired. Sign in again."
            return false
        } catch {
            lastSyncError = error.localizedDescription
            syncStatus = .error(error.localizedDescription)
            return false
        }
    }

    private func waitForFreshPullBeforeLiveTimerAction(timeoutNanoseconds: UInt64) async {
        let targetTask: Task<Void, Never>
        if let existingPull = inFlightPullTask {
            targetTask = existingPull
        } else if needsForegroundPullBeforeLiveAction || sseTask == nil {
            targetTask = Task { @MainActor [weak self] in
                await self?.pullFromServer()
            }
        } else if let existingResume = inFlightResumeTask {
            targetTask = existingResume
        } else {
            return
        }

        await awaitWithTimeout(targetTask, timeoutNanoseconds: timeoutNanoseconds)
    }

    private func awaitWithTimeout(
        _ targetTask: Task<Void, Never>,
        timeoutNanoseconds: UInt64
    ) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let box = TimeoutRaceBox(continuation: continuation)

            box.timeoutTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: timeoutNanoseconds)
                guard !Task.isCancelled else { return }
                box.complete()
            }

            Task { @MainActor in
                await targetTask.value
                box.complete()
            }
        }
    }

    public func startRealtimeSync() {
        stopRealtimeSync()
        guard let apiClient,
              isSignedInWithApple,
              !isDemoPreview,
              sessionStage == .ready,
              (accessToken != nil || refreshToken != nil)
        else { return }

        let backoffScheduleSeconds: [UInt64] = [2, 5, 15, 30]
        sseTask = Task { [weak self] in
            var attempt = 0
            while !Task.isCancelled {
                guard let self,
                      self.isSignedInWithApple,
                      !self.isDemoPreview,
                      self.sessionStage == .ready
                else { break }

                let token: String
                if let current = self.accessToken, !current.isEmpty {
                    token = current
                } else {
                    do {
                        token = try await self.refreshAccessTokenIfPossible()
                    } catch {
                        break
                    }
                }

                let stream = apiClient.syncStream(accessToken: token)
                var receivedFrame = false
                do {
                    for try await notification in stream {
                        if Task.isCancelled { break }
                        receivedFrame = true
                        attempt = 0
                        if notification.entityType == "household_join_requests"
                            || notification.entityType == "households"
                            || notification.entityType == "household_invites"
                            || notification.entityType == "household_members"
                        {
                            await self.refreshHouseholdAsync()
                        } else if (notification.entityType == "events" || notification.entityType == "event"),
                                  let watermark = self.serverWatermark,
                                  notification.updatedAt <= watermark
                        {
                            continue
                        } else {
                            await self.pullFromServer()
                        }
                    }
                } catch BackendAPIError.unauthorized {
                    if Task.isCancelled { break }
                    do {
                        _ = try await self.refreshAccessTokenIfPossible()
                        attempt = 0
                        continue
                    } catch {
                        break
                    }
                } catch is CancellationError {
                    break
                } catch {
                    // Transient stream disconnect: reconnect using exponential backoff below.
                }

                if Task.isCancelled || !self.isSignedInWithApple || self.isDemoPreview || self.sessionStage != .ready {
                    break
                }
                if receivedFrame {
                    attempt = 0
                }
                let delaySeconds = backoffScheduleSeconds[min(attempt, backoffScheduleSeconds.count - 1)]
                attempt += 1
                try? await Task.sleep(nanoseconds: delaySeconds * 1_000_000_000)
            }
        }
    }

    public func stopRealtimeSync() {
        sseTask?.cancel()
        sseTask = nil
    }

    // MARK: - Internal Auth & Session Helpers

    private func refreshAccessTokenIfPossible() async throws -> String {
        if let existingTask = inFlightRefreshTask {
            return try await existingTask.value
        }

        guard let apiClient, let currentRefresh = refreshToken, !currentRefresh.isEmpty else {
            handleExpiredSession()
            throw BackendAPIError.unauthorized
        }

        let deviceId = tokenStore.loadOrCreateDeviceId()
        let task = Task<String, Error> { @MainActor [weak self] in
            let session = try await apiClient.refreshSession(
                RefreshTokenRequest(refreshToken: currentRefresh, deviceId: deviceId)
            )
            guard let self else { return session.accessToken }
            self.saveSessionTokens(session, deviceId: deviceId)
            self.currentUserId = session.user.id
            if let serverEmail = self.trimmedNonEmpty(session.user.primaryEmail) {
                self.authEmail = serverEmail
            }
            if let serverName = self.trimmedNonEmpty(session.user.displayName) {
                self.displayName = serverName
            }
            if self.hasCompletedHouseholdSetup {
                if let matchingHousehold = session.households.first(where: { $0.id == self.household.id }) {
                    self.household = matchingHousehold
                } else if let firstHousehold = session.households.first {
                    self.household = firstHousehold
                }
            }
            self.isSignedInWithApple = true
            self.lastSyncError = nil
            self.persistState()
            return session.accessToken
        }

        inFlightRefreshTask = task
        do {
            let newAccessToken = try await task.value
            inFlightRefreshTask = nil
            return newAccessToken
        } catch {
            inFlightRefreshTask = nil
            if let apiError = error as? BackendAPIError, apiError == .unauthorized {
                handleExpiredSession()
            }
            throw error
        }
    }

    private func saveSessionTokens(_ session: AuthSessionResponse, deviceId: String) {
        let expiresAt = Date().addingTimeInterval(TimeInterval(session.expiresIn))
        let stored = StoredAuthTokens(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken,
            expiresAt: expiresAt,
            deviceId: deviceId
        )
        try? tokenStore.save(stored)
        accessToken = session.accessToken
        refreshToken = session.refreshToken
    }

    private func handleExpiredSession() {
        stopRealtimeSync()
        try? tokenStore.clear()
        accessToken = nil
        refreshToken = nil
        activeNapEventId = nil
        activePump = nil
        lastPushWatermark = nil
        needsFollowUpPull = false
        needsForegroundPullBeforeLiveAction = false
        pendingJoinRequest = nil
        isSignedInWithApple = false
        isDemoPreview = false
        sessionStage = .signedOut
        let message = "Session expired. Sign in again."
        lastSyncError = message
        syncStatus = .error(message)
        persistState()
        reschedulePumpNotifications()
    }

    // MARK: - Internal Helpers

    private static func sanitizeDurationMinutes(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1_440.0)
    }

    private static func sanitizeVolumeMl(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 10_000.0)
    }

    private static func sanitizeVolumeInput(_ value: Double, unit: VolumeUnit) -> Double {
        guard value.isFinite else { return 0 }
        let maxInput = unit == .oz ? UnitConversion.mlToOz(10_000.0) : 10_000.0
        return min(max(value, 0), maxInput)
    }

    private func latestOpenSleepEvent() -> EventDTO? {
        activeEvents
            .filter { $0.profileId == profile.id && $0.eventType == .sleep && $0.isOpenLiveTimer }
            .max { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.updatedAt < rhs.updatedAt
            }
    }

    private func latestOpenSleepEventIndex() -> Int? {
        guard let target = latestOpenSleepEvent() else { return nil }
        return events.firstIndex(where: { $0.id == target.id })
    }

    private func activeOpenSleepEventIndex() -> Int? {
        if let activeId = activeNapEventId,
           let idx = events.firstIndex(where: {
               $0.id == activeId && $0.profileId == profile.id && $0.eventType == .sleep && $0.isOpenLiveTimer
           })
        {
            return idx
        }
        return latestOpenSleepEventIndex()
    }

    private func latestOpenNursingEvent() -> EventDTO? {
        activeEvents
            .filter { $0.profileId == profile.id && $0.eventType == .feeding && $0.isOpenLiveTimer }
            .max { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.updatedAt < rhs.updatedAt
            }
    }

    private func latestOpenNursingEventIndex() -> Int? {
        guard let target = latestOpenNursingEvent() else { return nil }
        return events.firstIndex(where: { $0.id == target.id })
    }

    private func latestOpenPumpEvent() -> EventDTO? {
        activeEvents
            .filter { $0.profileId == profile.id && $0.eventType == .pump && $0.isOpenLiveTimer }
            .max { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.updatedAt < rhs.updatedAt
            }
    }

    private func latestOpenPumpEventIndex() -> Int? {
        guard let target = latestOpenPumpEvent() else { return nil }
        return events.firstIndex(where: { $0.id == target.id })
    }

    private static func nextMillisecond(after date: Date) -> Date {
        let nextMs = epochMilliseconds(date) + 1
        // Add +0.25ms sub-millisecond cushion so binary64 truncation in Foundation's
        // ISO8601FormatStyle always serializes strictly greater than `date` on the wire.
        let bumped = Date(timeIntervalSince1970: (Double(nextMs) + 0.25) / 1000.0)
        return bumped > date ? bumped : date.addingTimeInterval(0.001)
    }

    private func nextMonotonicUpdatedAt(after existingUpdatedAt: Date? = nil) -> Date {
        var candidate = now
        let floors = [existingUpdatedAt, serverWatermark, lastPushWatermark].compactMap { $0 }
        if let maxFloor = floors.max(),
           candidate <= maxFloor || Self.epochMilliseconds(candidate) <= Self.epochMilliseconds(maxFloor)
        {
            candidate = Self.nextMillisecond(after: maxFloor)
        }
        return candidate
    }

    private func pendingOutboxEventIDs() -> Set<UUID> {
        Set(outbox.compactMap { $0.entityKind == .event ? $0.entityId : nil })
    }

    private func reconcileActiveTimersFromEvents() {
        let pendingOutboxEventIds = pendingOutboxEventIDs()

        // 1. Sleep / Nap live timer
        if let activeId = activeNapEventId, pendingOutboxEventIds.contains(activeId) {
            // Keep unsynced local sleep session authoritative until flushOutbox() delivers it.
            if let open = events.first(where: {
                $0.id == activeId && $0.profileId == profile.id && $0.eventType == .sleep && $0.isOpenLiveTimer
            }) {
                activeNapStart = open.startedAt
            }
        } else if let openSleep = latestOpenSleepEvent() {
            activeNapStart = openSleep.startedAt
            activeNapEventId = openSleep.id
        } else {
            activeNapStart = nil
            activeNapEventId = nil
        }

        // 2. Nursing live timer
        if let activeId = activeNursing?.eventId, pendingOutboxEventIds.contains(activeId) {
            // Keep unsynced local nursing session authoritative until flushOutbox() delivers it.
        } else if let openNursing = latestOpenNursingEvent(),
                  case .feeding(let meta) = openNursing.metadata
        {
            activeNursing = ActiveNursingSession(
                eventId: openNursing.id,
                startedAt: openNursing.startedAt,
                leftAccumulatedSeconds: TimeInterval(meta.leftDurationSeconds ?? 0),
                rightAccumulatedSeconds: TimeInterval(meta.rightDurationSeconds ?? 0),
                activeSide: meta.activeSide,
                activeSegmentStartedAt: meta.activeSegmentStartedAt,
                lastActiveSide: meta.lastSide ?? meta.activeSide
            )
        } else if activeNursing?.eventId != nil {
            activeNursing = nil
        }

        // 3. Pump live timer
        if let activeId = activePump?.eventId, pendingOutboxEventIds.contains(activeId) {
            // Keep unsynced local pump session authoritative until flushOutbox() delivers it.
        } else if let openPump = latestOpenPumpEvent(),
                  case .pump(let meta) = openPump.metadata
        {
            activePump = ActivePumpSession(
                eventId: openPump.id,
                startedAt: openPump.startedAt,
                leftAccumulatedSeconds: TimeInterval(meta.leftDurationSeconds ?? 0),
                rightAccumulatedSeconds: TimeInterval(meta.rightDurationSeconds ?? 0),
                leftSegmentStartedAt: meta.leftSegmentStartedAt,
                rightSegmentStartedAt: meta.rightSegmentStartedAt,
                sessionAccumulatedSeconds: TimeInterval(meta.sessionAccumulatedSeconds ?? 0),
                sessionSegmentStartedAt: meta.sessionSegmentStartedAt
            )
        } else if activePump?.eventId != nil {
            activePump = nil
        }
    }

    private func derivedNursingSide(
        leftSeconds: TimeInterval,
        rightSeconds: TimeInterval,
        activeSide: BreastSide?,
        lastSide: BreastSide?
    ) -> BreastSide {
        let hasLeft = leftSeconds > 0 || activeSide == .left
        let hasRight = rightSeconds > 0 || activeSide == .right
        if hasLeft && hasRight { return .both }
        if hasLeft { return .left }
        if hasRight { return .right }
        return lastSide ?? activeSide ?? .left
    }

    private func makeLivePumpMetadata(for session: ActivePumpSession, asOf date: Date) -> PumpMetadata {
        PumpMetadata(
            amountMl: nil,
            displayUnit: preferredUnit,
            side: session.derivedSide(asOf: date),
            durationMinutes: nil,
            leftAmountMl: nil,
            rightAmountMl: nil,
            leftDurationSeconds: Int(session.leftAccumulatedSeconds.rounded()),
            rightDurationSeconds: Int(session.rightAccumulatedSeconds.rounded()),
            isTimerActive: true,
            leftSegmentStartedAt: session.leftSegmentStartedAt,
            rightSegmentStartedAt: session.rightSegmentStartedAt,
            sessionAccumulatedSeconds: Int(session.sessionAccumulatedSeconds.rounded()),
            sessionSegmentStartedAt: session.sessionSegmentStartedAt
        )
    }

    private func upsertLivePumpEvent(for session: ActivePumpSession) -> UUID {
        let liveMeta = makeLivePumpMetadata(for: session, asOf: now)
        if let existingId = session.eventId,
           let idx = events.firstIndex(where: { $0.id == existingId && $0.deletedAt == nil })
        {
            var updated = events[idx]
            updated.startedAt = session.startedAt
            updated.endedAt = nil
            updated.metadata = .pump(liveMeta)
            updated.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
            updated.updatedBy = currentUserId
            events[idx] = updated
            enqueueEventOutbox(updated, operation: .upsert)
            return updated.id
        }
        if let idx = latestOpenPumpEventIndex() {
            var updated = events[idx]
            updated.startedAt = session.startedAt
            updated.endedAt = nil
            updated.metadata = .pump(liveMeta)
            updated.updatedAt = nextMonotonicUpdatedAt(after: events[idx].updatedAt)
            updated.updatedBy = currentUserId
            events[idx] = updated
            enqueueEventOutbox(updated, operation: .upsert)
            return updated.id
        }
        let openEvent = makeEvent(
            type: .pump,
            startedAt: session.startedAt,
            endedAt: nil,
            metadata: .pump(liveMeta)
        )
        events.append(openEvent)
        enqueueEventOutbox(openEvent, operation: .upsert)
        return openEvent.id
    }

    private func makeTimeOfDay(
        onDayOf referenceDate: Date,
        minutesFromMidnight: Int,
        calendar: Calendar
    ) -> Date {
        let clampedMinutes = min(max(minutesFromMidnight, 0), 1439)
        var components = calendar.dateComponents([.year, .month, .day], from: referenceDate)
        components.timeZone = calendar.timeZone
        components.hour = clampedMinutes / 60
        components.minute = clampedMinutes % 60
        components.second = 0
        if let date = calendar.date(from: components) {
            return date
        }
        let startOfDay = calendar.startOfDay(for: referenceDate)
        return startOfDay.addingTimeInterval(TimeInterval(clampedMinutes * 60))
    }

    private func makeEvent(
        type: EventType,
        startedAt: Date,
        endedAt: Date? = nil,
        notes: String? = nil,
        metadata: EventMetadata,
        source: EventSource = .manual,
        scanId: UUID? = nil,
        externalId: String? = nil
    ) -> EventDTO {
        refreshWallClockIfLive()
        return EventDTO(
            id: UUID(),
            profileId: profile.id,
            eventType: type,
            startedAt: startedAt,
            endedAt: endedAt,
            timezone: profile.defaultTimezone,
            notes: notes,
            metadata: metadata,
            source: source,
            scanId: scanId,
            externalId: externalId,
            createdBy: currentUserId,
            updatedBy: currentUserId,
            createdAt: now,
            updatedAt: nextMonotonicUpdatedAt(),
            deletedAt: nil
        )
    }

    private func commitNewEvents(_ newEvents: [EventDTO], toastMessage: String) {
        let affectsPump = newEvents.contains(where: { $0.eventType == .pump })
        appendEvents(newEvents)
        if affectsPump {
            reschedulePumpNotifications()
        }
        let ids = Set(newEvents.map(\.id))
        showToast(toastMessage) { [weak self] in
            self?.removeNewlyCreatedEvents(ids: ids)
        }
    }

    private func appendEvents(_ newEvents: [EventDTO]) {
        guard !newEvents.isEmpty else { return }
        events.append(contentsOf: newEvents)

        var outboxIndexByEventId: [UUID: Int] = [:]
        outboxIndexByEventId.reserveCapacity(outbox.count + newEvents.count)
        for (idx, item) in outbox.enumerated() where item.entityKind == .event {
            if outboxIndexByEventId[item.entityId] == nil {
                outboxIndexByEventId[item.entityId] = idx
            }
        }

        let encoder = BlythesLifeJSONCoding.makeEncoder()
        for event in newEvents {
            guard let data = try? encoder.encode(event) else { continue }
            let item = SyncOutboxItem(
                entityKind: .event,
                entityId: event.id,
                operation: .upsert,
                payload: data,
                createdAt: now
            )
            if let existingIdx = outboxIndexByEventId[event.id] {
                outbox[existingIdx] = item
            } else {
                outboxIndexByEventId[event.id] = outbox.count
                outbox.append(item)
            }
        }

        persistState()
        triggerBackgroundFlush()
    }

    private func removeNewlyCreatedEvents(ids: Set<UUID>) {
        let affectsPump = events.contains(where: { ids.contains($0.id) && $0.eventType == .pump })
        events.removeAll { ids.contains($0.id) }
        outbox.removeAll { $0.entityKind == .event && ids.contains($0.entityId) }
        persistState()
        if affectsPump {
            reschedulePumpNotifications()
        }
    }

    private func mergeRemoteEvents(_ remoteEvents: [EventDTO]) {
        guard !remoteEvents.isEmpty else { return }
        let pendingOutboxEventIds = pendingOutboxEventIDs()
        var eventIndexById: [UUID: Int] = [:]
        eventIndexById.reserveCapacity(events.count + remoteEvents.count)
        for (idx, existing) in events.enumerated() {
            if eventIndexById[existing.id] == nil {
                eventIndexById[existing.id] = idx
            }
        }

        for remote in remoteEvents {
            guard remote.profileId == profile.id else { continue }
            if pendingOutboxEventIds.contains(remote.id) {
                continue
            }
            if let idx = eventIndexById[remote.id] {
                if remote.updatedAt >= events[idx].updatedAt {
                    events[idx] = remote
                }
            } else {
                eventIndexById[remote.id] = events.count
                events.append(remote)
            }
        }
    }

    private func enqueueEventOutbox(_ event: EventDTO, operation: SyncOutboxOperation) {
        if let item = try? SyncOutboxItem.event(event, operation: operation, createdAt: now) {
            if let existingIdx = outbox.firstIndex(where: { $0.entityKind == .event && $0.entityId == event.id }) {
                outbox[existingIdx] = item
            } else {
                outbox.append(item)
            }
        }
    }

    private func enqueueProfileOutbox(_ profile: ProfileDTO) {
        if let item = try? SyncOutboxItem.profile(profile, operation: .upsert, createdAt: now) {
            if let existingIdx = outbox.firstIndex(where: { $0.entityKind == .profile && $0.entityId == profile.id }) {
                outbox[existingIdx] = item
            } else {
                outbox.append(item)
            }
        }
    }

    private func persistState() {
        // Never overwrite real on-disk state while previewing sample data in a live-configured app.
        if isDemoPreview && apiClient != nil {
            return
        }
        let snapshot = PersistedAppState(
            profile: profile,
            household: household,
            currentUserId: currentUserId,
            events: events,
            activeNapStart: activeNapStart,
            activeNursingSession: activeNursing,
            activePumpSession: activePump,
            pendingScans: scannedSheets,
            outbox: outbox,
            serverWatermark: serverWatermark,
            preferredUnit: preferredUnit,
            colorMode: colorModePreference,
            authEmail: authEmail,
            displayName: displayName,
            isSignedInWithApple: isSignedInWithApple,
            hasCompletedHouseholdSetup: hasCompletedHouseholdSetup,
            isDemoPreview: isDemoPreview,
            pendingJoinRequest: pendingJoinRequest,
            pumpNotificationSettings: pumpNotificationSettings
        )
        storage.saveAsync(snapshot)
        lastPersistError = nil
    }

    private func triggerBackgroundFlush() {
        guard apiClient != nil,
              !isDemoPreview,
              sessionStage == .ready,
              (accessToken != nil || refreshToken != nil)
        else { return }
        if isFlushingOutbox {
            needsAnotherOutboxFlush = true
            return
        }
        Task { [weak self] in
            await self?.flushOutbox()
        }
    }

    private func showToast(_ message: String, undo: (@MainActor () -> Void)?) {
        toastDismissTask?.cancel()
        undoAction = undo
        let newToast = ToastState(message: message, canUndo: undo != nil)
        toast = newToast
        let toastId = newToast.id
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            guard !Task.isCancelled, let self, self.toast?.id == toastId else { return }
            self.toast = nil
            self.undoAction = nil
        }
    }

    private func trimmedNonEmpty(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func currentDeviceName() -> String {
        #if os(iOS) && canImport(UIKit)
        let name = UIDevice.current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "iPhone" : name
        #else
        let host = ProcessInfo.processInfo.hostName.trimmingCharacters(in: .whitespacesAndNewlines)
        return host.isEmpty ? "Apple Device" : host
        #endif
    }

    private static func formatCalendarDateISO(_ date: Date, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2026
        let month = comps.month ?? 1
        let day = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    private static func selectPreferredHousehold(
        from households: [HouseholdDTO],
        profiles: [ProfileDTO]
    ) -> HouseholdDTO? {
        guard !households.isEmpty else { return nil }
        let activeProfileHouseholdIds = Set(profiles.filter { $0.deletedAt == nil }.map(\.householdId))

        var best = households[0]
        var bestMembers = best.members?.count ?? 0
        var bestHasProfile = activeProfileHouseholdIds.contains(best.id)

        for candidate in households.dropFirst() {
            let candidateMembers = candidate.members?.count ?? 0
            let candidateHasProfile = activeProfileHouseholdIds.contains(candidate.id)

            if candidateMembers > bestMembers
                || (candidateMembers == bestMembers && candidateHasProfile && !bestHasProfile)
            {
                best = candidate
                bestMembers = candidateMembers
                bestHasProfile = candidateHasProfile
            }
        }
        return best
    }

    private static func resolveTrackedJoinRequest(
        currentId: UUID?,
        from requests: [HouseholdJoinRequestDTO]
    ) -> HouseholdJoinRequestDTO? {
        if let currentId, let matched = requests.first(where: { $0.id == currentId }) {
            return matched
        }
        return requests.sorted(by: { $0.createdAt > $1.createdAt }).first
    }

    private static func generateLocalInviteCode() -> String {
        let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        return String((0 ..< 8).map { _ in alphabet[Int.random(in: 0 ..< alphabet.count)] })
    }

    private static func buildScanSubtitle(from drafts: [ScanReviewDraftItem]) -> String {
        let newCount = drafts.filter { $0.matchAction == .create && !$0.isSuggestion }.count
        let updateCount = drafts.filter { $0.matchAction == .updateExisting }.count
        let suggestedCount = drafts.filter(\.isSuggestion).count
        let duplicateCount = drafts.filter { $0.matchAction == .skipDuplicate }.count

        var parts: [String] = []
        if newCount > 0 { parts.append("\(newCount) new") }
        if updateCount > 0 { parts.append("\(updateCount) updated") }
        if suggestedCount > 0 { parts.append("\(suggestedCount) suggested") }
        if duplicateCount > 0 { parts.append("\(duplicateCount) already logged") }
        return parts.isEmpty ? "No new entries found" : parts.joined(separator: " · ")
    }
}
