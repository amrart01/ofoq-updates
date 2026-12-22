import WidgetKit
import SwiftUI

private let names: [String: String] = ["f": "الفجر", "d": "الظهر", "a": "العصر", "m": "المغرب", "i": "العشاء"]

struct Prayer { let key: String; let at: Date }

struct PEntry: TimelineEntry {
    let date: Date
    let city: String
    let upcoming: [Prayer]
}

private func load() -> (String, [Prayer]) {
    let (c, l) = shared()
    if l.contains(where: { $0.at > Date() }) { return (c, l) }
    // من غير بيانات من التطبيق: نحسب لمدينة السادات بدل ما الويدجت تفضل فاضية
    var out: [Prayer] = []
    for q in -1..<8 {
        out += PrayerMath.day(Date().addingTimeInterval(Double(q) * 86400), lat: 30.38, lon: 30.51).map { Prayer(key: $0.0, at: $0.1) }
    }
    return ("مدينة السادات", out)
}

private func shared() -> (String, [Prayer]) {
    guard let s = AppGroup.defaults?.string(forKey: "times"),
          let d = s.data(using: .utf8),
          let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
          let l = o["l"] as? [[Any]] else { return ("", []) }
    var out: [Prayer] = []
    for e in l where e.count == 2 {
        if let ms = (e[0] as? NSNumber)?.doubleValue, let k = e[1] as? String {
            out.append(Prayer(key: k, at: Date(timeIntervalSince1970: ms / 1000)))
        }
    }
    out.sort { $0.at < $1.at }
    return ((o["city"] as? String) ?? "", out)
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PEntry {
        PEntry(date: Date(), city: "", upcoming: [Prayer(key: "d", at: Date().addingTimeInterval(5400))])
    }
    func getSnapshot(in context: Context, completion: @escaping (PEntry) -> Void) {
        let (c, all) = load()
        completion(PEntry(date: Date(), city: c, upcoming: all.filter { $0.at > Date() }))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PEntry>) -> Void) {
        let (c, all) = load()
        let now = Date()
        var entries = [PEntry(date: now, city: c, upcoming: all.filter { $0.at > now })]
        for p in all where p.at > now {
            entries.append(PEntry(date: p.at, city: c, upcoming: all.filter { $0.at > p.at }))
            if entries.count > 40 { break }
        }
        completion(Timeline(entries: entries, policy: .after(Calendar.current.date(byAdding: .hour, value: 12, to: now) ?? now)))
    }
}

private let gold = Color(red: 0.96, green: 0.81, blue: 0.63)

private func hm(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "ar")
    f.dateFormat = "h:mm a"
    return f.string(from: d)
}

private let sky = LinearGradient(colors: [Color(red: 0.05, green: 0.09, blue: 0.16), Color(red: 0.16, green: 0.22, blue: 0.36)], startPoint: .top, endPoint: .bottom)

private extension View {
    /// iOS 17 بيطلب الخلفية بالطريقة دي، ومن غيرها الويدجت مش بترسم محتواها
    @ViewBuilder func skyBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) { sky }
        } else {
            background(sky)
        }
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: PEntry

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.layoutDirection, .rightToLeft)
            .skyBackground()
    }

    @ViewBuilder private var content: some View {
        if let n = e.upcoming.first {
            if family == .systemMedium { medium(n) } else { next(n, big: false).padding(10) }
        } else {
            Text("افتح أفق لتحديد المواقيت").font(.footnote).foregroundColor(gold).multilineTextAlignment(.center).padding()
        }
    }

    private func next(_ n: Prayer, big: Bool) -> some View {
        VStack(spacing: 4) {
            Text("الصلاة الجاية").font(.caption).foregroundColor(.white.opacity(0.75))
            Text(names[n.key] ?? "").font(big ? .title.bold() : .title2.bold()).foregroundColor(gold)
            Text(hm(n.at)).font(.subheadline).foregroundColor(.white)
            Text(n.at, style: .timer).font(.footnote.monospacedDigit()).foregroundColor(.white.opacity(0.85)).multilineTextAlignment(.center)
            if !e.city.isEmpty { Text(e.city).font(.caption2).foregroundColor(.white.opacity(0.65)).lineLimit(1) }
        }
        .frame(maxWidth: .infinity)
    }

    private func medium(_ n: Prayer) -> some View {
        HStack(spacing: 14) {
            next(n, big: true)
            VStack(spacing: 7) {
                ForEach(Array(e.upcoming.prefix(4).enumerated()), id: \.offset) { _, p in
                    HStack {
                        Text(names[p.key] ?? "").font(.footnote.bold()).foregroundColor(gold)
                        Spacer()
                        Text(hm(p.at)).font(.footnote).foregroundColor(.white.opacity(0.9))
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(16)
    }
}

@main
struct OfoqWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OfoqPrayer", provider: Provider()) { e in
            WidgetView(e: e)
        }
        .configurationDisplayName("مواقيت الصلاة")
        .description("الصلاة الجاية والعدّاد التنازلي")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
