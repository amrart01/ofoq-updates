import Foundation
import UserNotifications
import WidgetKit

/// يجدول إشعارات الأذكار والأذان (iOS يسمح بـ٦٤ إشعار معلّق، فبنجدول الأقرب وبنعيد الجدولة كل ما التطبيق يفتح)
final class Notifier {
    static let shared = Notifier()
    private let ud = UserDefaults.standard
    private let center = UNUserNotificationCenter.current()
    var allowed = false

    func refreshStatus(_ done: (() -> Void)? = nil) {
        center.getNotificationSettings { s in
            self.allowed = (s.authorizationStatus == .authorized || s.authorizationStatus == .provisional)
            DispatchQueue.main.async { done?() }
        }
    }

    func ask(_ done: (() -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            self.allowed = ok
            if ok { self.reschedule() }
            DispatchQueue.main.async { done?() }
        }
    }

    func save(key: String, json: String) {
        ud.set(json, forKey: key)
        reschedule()
    }

    private func obj(_ key: String) -> [String: Any] {
        guard let s = ud.string(forKey: key), let d = s.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return [:] }
        return o
    }

    private func num(_ v: Any?) -> Double { (v as? NSNumber)?.doubleValue ?? 0 }

    private func toneFile() -> String? {
        let t = ud.string(forKey: "tone") ?? "n1"
        if t == "x0" { return nil }
        if t.hasPrefix("n"), t.count == 2 { return t + ".caf" }
        return "default"
    }

    private func sound(_ name: String?) -> UNNotificationSound? {
        guard let n = name else { return nil }
        if n == "default" { return .default }
        if Bundle.main.url(forResource: String(n.dropLast(4)), withExtension: "caf") != nil {
            return UNNotificationSound(named: UNNotificationSoundName(n))
        }
        return .default
    }

    private struct Item { let at: Date; let title: String; let body: String; let sound: String? }

    func reschedule() {
        guard allowed else { return }
        var items: [Item] = []
        let now = Date()
        let cal = Calendar.current
        let tone = toneFile()

        // التذكيرات اليومية
        let r = obj("rem")
        if (r["on"] as? Bool) ?? false {
            let daily: [(String, String, String)] = [
                ("m", "أذكار الصباح", "وقت أذكار الصباح، خُد دقيقة مع ربنا"),
                ("e", "أذكار المساء", "وقت أذكار المساء، متنساش وردك"),
                ("n", "أذكار النوم", "قبل ما تنام، اقرأ أذكار النوم"),
                ("w", "دعاء اليوم", "افتح أفق واقرأ دعاء النهارده"),
                ("q", "وردك من القرآن", "وردك مستنيك، ولو صفحة")
            ]
            for day in 0..<7 {
                guard let base = cal.date(byAdding: .day, value: day, to: cal.startOfDay(for: now)) else { continue }
                for (k, title, body) in daily {
                    guard let o = r[k] as? [String: Any], (o["on"] as? Bool) == true else { continue }
                    let at = base.addingTimeInterval(num(o["t"]) * 60)
                    if at > now { items.append(Item(at: at, title: title, body: body, sound: tone)) }
                }
                for (k, title, body) in [("s", "صلّ على النبي ﷺ", "اللهم صلّ وسلّم على نبينا محمد"), ("i", "استغفر الله", "أستغفر الله العظيم وأتوب إليه")] {
                    guard let o = r[k] as? [String: Any], (o["on"] as? Bool) == true else { continue }
                    var voiceSound = tone
                    if (o["snd"] as? Bool) != false, let vid = o["v"] as? String, vid.range(of: "^[sr][0-9]+$", options: .regularExpression) != nil,
                       Bundle.main.url(forResource: vid, withExtension: "caf") != nil { voiceSound = vid + ".caf" }
                    let a = num(o["a"]), b = num(o["b"]), ev = max(15, num(o["ev"]))
                    var m = a
                    var guardN = 0
                    while m <= b && guardN < 40 {
                        let at = base.addingTimeInterval(m * 60)
                        if at > now { items.append(Item(at: at, title: title, body: body, sound: voiceSound)) }
                        m += ev
                        guardN += 1
                    }
                }
            }
        }

        // الأذان
        let a = obj("adhan")
        if (a["on"] as? Bool) ?? false, let l = a["l"] as? [[Any]] {
            let city = (a["city"] as? String) ?? ""
            let names = ["f": "الفجر", "d": "الظهر", "a": "العصر", "m": "المغرب", "i": "العشاء"]
            let v = (a["v"] as? String) ?? "a8"
            let adhanSound = (v.range(of: "^a[1-9]$", options: .regularExpression) != nil && Bundle.main.url(forResource: v, withExtension: "caf") != nil) ? v + ".caf" : "a8.caf"
            let pre = num(a["pre"])
            for e in l where e.count == 2 {
                let ms = num(e[0])
                guard let key = e[1] as? String else { continue }
                let at = Date(timeIntervalSince1970: ms / 1000)
                if at <= now { continue }
                if key.hasPrefix("p"), let nm = names[String(key.dropFirst())] {
                    items.append(Item(at: at, title: "أذان \(nm) بعد \(Int(pre)) دقيقة", body: "جهّز نفسك للصلاة، حسب توقيت \(city)", sound: tone))
                } else if let nm = names[key] {
                    items.append(Item(at: at, title: "حان الآن موعد أذان \(nm)", body: "حسب توقيت \(city)", sound: adhanSound))
                }
            }
        }

        // الأذان له حصة ثابتة عشان تذكيرات الصلاة على النبي ما تاكلش الـ٦٠ إشعار كلهم
        let adhanItems = items.filter { $0.sound != nil && $0.sound!.hasPrefix("a") }.sorted { $0.at < $1.at }
        let otherItems = items.filter { !($0.sound != nil && $0.sound!.hasPrefix("a")) }.sorted { $0.at < $1.at }
        let pick = (Array(adhanItems.prefix(30)) + Array(otherItems.prefix(60 - min(30, adhanItems.count)))).sorted { $0.at < $1.at }
        center.removeAllPendingNotificationRequests()
        for (i, it) in pick.enumerated() {
            let c = UNMutableNotificationContent()
            c.title = it.title
            c.body = it.body
            if let s = sound(it.sound) { c.sound = s }
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: it.at)
            let trig = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "ofoq-\(i)", content: c, trigger: trig), withCompletionHandler: nil)
        }
    }

    func test(adhan: Bool) {
        guard allowed else { ask(); return }
        let c = UNMutableNotificationContent()
        c.title = adhan ? "تجربة الأذان" : "أفق"
        c.body = adhan ? "كده الأذان هيجيلك وقت الصلاة" : "تجربة التنبيه"
        let v = (obj("adhan")["v"] as? String) ?? "a8"
        c.sound = adhan ? sound((v.range(of: "^a[1-9]$", options: .regularExpression) != nil && Bundle.main.url(forResource: v, withExtension: "caf") != nil) ? v + ".caf" : "a8.caf") : sound(toneFile())
        let t = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        center.add(UNNotificationRequest(identifier: "ofoq-test", content: c, trigger: t), withCompletionHandler: nil)
    }

    func saveTimes(_ json: String) {
        UserDefaults(suiteName: "group.app.ofoq.adhkar")?.set(json, forKey: "times")
        WidgetCenter.shared.reloadAllTimelines()
    }

    func setTone(_ t: String) { ud.set(t, forKey: "tone"); reschedule() }
}
