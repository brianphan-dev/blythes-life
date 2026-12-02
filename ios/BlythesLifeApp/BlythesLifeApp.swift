import SwiftUI
import BlythesLifeUI
#if canImport(UserNotifications)
import UserNotifications
#endif

#if canImport(UserNotifications)
private struct UncheckedSendableClosure: @unchecked Sendable {
    let call: () -> Void
}

private final class BlythesLifeNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = BlythesLifeNotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if Thread.isMainThread {
            completionHandler([.banner, .sound])
        } else {
            let finish = UncheckedSendableClosure {
                completionHandler([.banner, .sound])
            }
            DispatchQueue.main.async {
                finish.call()
            }
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let kind = response.notification.request.content.userInfo["kind"] as? String
        if Thread.isMainThread {
            if kind == "pump" {
                MainActor.assumeIsolated {
                    BlythesLifeNotificationRouter.shared.requestOpenLogSheet(.pump)
                }
            }
            completionHandler()
        } else {
            let finish = UncheckedSendableClosure {
                completionHandler()
            }
            DispatchQueue.main.async {
                if kind == "pump" {
                    MainActor.assumeIsolated {
                        BlythesLifeNotificationRouter.shared.requestOpenLogSheet(.pump)
                    }
                }
                finish.call()
            }
        }
    }
}
#endif

@main
struct BlythesLifeApp: App {
    init() {
        #if canImport(UserNotifications)
        UNUserNotificationCenter.current().delegate = BlythesLifeNotificationDelegate.shared
        #endif
    }

    var body: some Scene {
        WindowGroup {
            BlythesLifeRootView()
        }
    }
}
