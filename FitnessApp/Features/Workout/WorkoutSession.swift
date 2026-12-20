import Foundation
import Observation
import UserNotifications
import FitnessCore

/// Which workout is on screen (full screen), shared by the tab shell and the Workout tab.
@Observable
final class ActiveWorkoutUI {
    var presented: Workout?
}

/// Rest countdown plus a local notification so it still alerts when the app is in the background.
@Observable
final class RestTimerController {
    var timer: RestTimer?
    private let notificationID = "rest-timer"

    func start(seconds: Int, now: Date = .now) {
        timer = RestTimer(startingAt: now, seconds: seconds)
        schedule(seconds: seconds)
    }

    func adjust(by seconds: Int, now: Date = .now) {
        guard var t = timer else { return }
        t.adjust(by: seconds, at: now)
        timer = t
        schedule(seconds: Int(t.remaining(at: now).rounded(.up)))
    }

    func stop() {
        timer = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID])
    }

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func schedule(seconds: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        guard seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Rest over"
        content.body = "Time for your next set."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger))
    }
}

func formatNumber(_ v: Double) -> String { String(format: "%g", v) }
