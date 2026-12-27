import Foundation
import UserNotifications
import WidgetKit

/// يجدول إشعارات الأذكار والأذان (iOS يسمح بـ٦٤ إشعار معلّق، فبنجدول الأقرب وبنعيد الجدولة كل ما التطبيق يفتح)
final class Notifier {
    static let shared = Notifier()
    private let ud = UserDefaults.standard
    private let center = UNUserNotificationCenter.current()
    var allowed = false
    var soundOn = true

    func refreshStatus(_ done: (() -> Void)? = nil) {
        center.getNotificationSettings { s in
            self.allowed = (s.authorizationStatus == .authorized || s.authorizationStatus == .provisional)
            self.soundOn = !self.allowed || s.soundSetting != .disabled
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

    private func has(_ id: String) -> Bool { Bundle.main.url(forResource: id, withExtension: "caf") != nil }

    /// صوت الصلاة على النبي (s) والاستغفار (i): التسجيل المختار، ولو ناقص يبقى الأول
    private func voiceFile(_ kind: String) -> String? {
        let o = obj("rem")[kind] as? [String: Any] ?? [:]
        if (o["snd"] as? Bool) == false { return toneFile() }
        let first = kind == "i" ? "r1" : "s1"
        let v = o["v"] as? String ?? first
        return (v.hasPrefix(String(first.prefix(1))) && has(v) ? v : first) + ".caf"
    }

    private func adhanFile() -> String {
        let v = obj("adhan")["v"] as? String ?? "a1"
        return (v.hasPrefix("a") && has(v) ? v : "a8") + ".caf"
    }

    private struct Item { let at: Date; let title: String; let body: String; let sound: String?; var rest: String? = nil; var hello: String? = nil }

    /// إشعار «لسه ما خلصتش» بيتشال أول ما ترجع للتطبيق
    static let restId = "ofoq-rest"
    func clearRest() { center.removeDeliveredNotifications(withIdentifiers: [Notifier.restId]) }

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
                    let voiceSound = voiceFile(k)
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
            let adhanSound = adhanFile()
            let pre = num(a["pre"])
            for e in l where e.count >= 2 {
                let ms = num(e[0])
                guard let key = e[1] as? String else { continue }
                let at = Date(timeIntervalSince1970: ms / 1000)
                if at <= now { continue }
                if e.count >= 4, let title = e[2] as? String, let body = e[3] as? String, !title.isEmpty {
                    // نص جاهز من التطبيق، زي تنبيه الشروق
                    items.append(Item(at: at, title: title, body: body, sound: tone, rest: key.hasPrefix("prs:") ? String(key.dropFirst(4)) : nil, hello: key.hasPrefix("pw:") ? String(key.dropFirst(3)) : nil))
                } else if key.hasPrefix("p"), let nm = names[String(key.dropFirst())] {
                    items.append(Item(at: at, title: "أذان \(nm) بعد \(Int(pre)) دقيقة", body: "جهّز نفسك للصلاة، حسب توقيت \(city)", sound: tone))
                } else if let nm = names[key] {
                    items.append(Item(at: at, title: "حان الآن موعد أذان \(nm)", body: "حسب توقيت \(city)", sound: adhanSound))
                }
            }
        }

        // الأذان له حصة ثابتة عشان تذكيرات الصلاة على النبي ما تاكلش الـ٦٠ إشعار كلهم
        let adhanItems = items.filter { $0.sound != nil && $0.sound!.hasPrefix("a") }.sorted { $0.at < $1.at }
        let otherItems = items.filter { !($0.sound != nil && $0.sound!.hasPrefix("a")) }.sorted { $0.at < $1.at }
        // ورسايل أفق ليها ١٢ مكان، عشان الجمعة والغياب يوصلوا حتى مع تذكيرات كل ساعة
        let hello = Array(otherItems.filter { $0.hello != nil }.prefix(12))
        let rest = otherItems.filter { $0.hello == nil }
        let pick = (Array(adhanItems.prefix(30)) + hello + Array(rest.prefix(60 - min(30, adhanItems.count) - hello.count))).sorted { $0.at < $1.at }
        center.removeAllPendingNotificationRequests()
        for (i, it) in pick.enumerated() {
            let c = UNMutableNotificationContent()
            c.title = it.title
            c.body = it.body
            if let s = sound(it.sound) { c.sound = s }
            if let k = it.rest ?? it.hello { c.userInfo = ["open": "o:" + k] }
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: it.at)
            let trig = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: it.rest == nil ? "ofoq-\(i)" : Notifier.restId, content: c, trigger: trig), withCompletionHandler: nil)
        }
    }

    func test(adhan: Bool, kind: String = "") {
        guard allowed else { ask(); return }
        let c = UNMutableNotificationContent()
        if adhan {
            c.title = "تجربة الأذان"; c.body = "كده الأذان هيجيلك وقت الصلاة"; c.sound = sound(adhanFile())
        } else if kind == "s" {
            c.title = "صلّ على النبي ﷺ"; c.body = "اللهم صلّ وسلّم على نبينا محمد"; c.sound = sound(voiceFile("s"))
        } else if kind == "i" {
            c.title = "استغفر الله"; c.body = "أستغفر الله العظيم وأتوب إليه"; c.sound = sound(voiceFile("i"))
        } else {
            c.title = "أفق"; c.body = "تجربة التنبيه"; c.sound = sound(toneFile())
        }
        let t = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        center.add(UNNotificationRequest(identifier: "ofoq-test", content: c, trigger: t), withCompletionHandler: nil)
    }

    func saveTimes(_ json: String) {
        AppGroup.defaults?.set(json, forKey: "times")
        WidgetCenter.shared.reloadAllTimelines()
    }

    func setTone(_ t: String) { ud.set(t, forKey: "tone"); reschedule() }
}
