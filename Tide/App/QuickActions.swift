import SwiftUI
import UIKit
import UserNotifications

/// The home-screen shortcut: long-press the app icon → "groceries" opens the
/// grocery list straight away, handy when you're already at the store.
final class QuickActions: ObservableObject {
    static let shared = QuickActions()
    static let groceries = "tide.groceries"

    /// A shortcut waiting to be opened, cleared once the home page handles it.
    @Published var pending: String?

    static func install() {
        UIApplication.shared.shortcutItems = [
            UIApplicationShortcutItem(
                type: groceries,
                localizedTitle: "groceries",
                localizedSubtitle: "your shopping list",
                icon: UIApplicationShortcutIcon(systemImageName: "basket"),
                userInfo: nil)
        ]
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        QuickActions.install()
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// Without this, iOS hides a notification while the app is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // opened from a closed app by the shortcut
        if let type = options.shortcutItem?.type { QuickActions.shared.pending = type }
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    /// opened from the background by the shortcut
    func windowScene(_ windowScene: UIWindowScene,
                     performActionFor shortcutItem: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        QuickActions.shared.pending = shortcutItem.type
        completionHandler(true)
    }
}
