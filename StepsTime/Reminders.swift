import UserNotifications

enum Reminders {
    private static let slots: [(hour: Int, minute: Int, text: String)] = [
        (11, 0, "בוקר טוב! כבר יצאנו היום? אני מרגיש דמעה מתקרבת 🥲"),
        (16, 30, "הי, זה צעדי. רק בודק אם בא לנו סיבוב קטן? 👟"),
        (19, 45, "אם עוד לא הלכנו היום, אני כנראה בוכה עכשיו. רק אומר. 😭"),
    ]

    static func enable() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            center.removeAllPendingNotificationRequests()
            for (i, slot) in slots.enumerated() {
                let content = UNMutableNotificationContent()
                content.title = "צעדי"
                content.body = slot.text
                content.sound = .default
                var when = DateComponents()
                when.hour = slot.hour
                when.minute = slot.minute
                let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
                center.add(UNNotificationRequest(identifier: "buddy-\(i)", content: content, trigger: trigger))
            }
        }
    }

    static func disable() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
