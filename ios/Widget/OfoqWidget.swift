import WidgetKit
import SwiftUI
import AppIntents
import CoreLocation

private let names: [String: String] = ["f": "الفجر", "d": "الظهر", "a": "العصر", "m": "المغرب", "i": "العشاء"]

struct Prayer { let key: String; let at: Date }

struct PEntry: TimelineEntry {
    let date: Date
    let city: String
    let tz: TimeZone
    let all: [Prayer]
    var next: Prayer? { all.first { $0.at > date } }
    var last: Prayer? { all.last { $0.at <= date } }
    /// صلوات اليوم اللي فيه الصلاة الجاية
    var today: [Prayer] {
        guard let n = next else { return [] }
        var c = Calendar(identifier: .gregorian); c.timeZone = tz
        return all.filter { c.isDate($0.at, inSameDayAs: n.at) }
    }
}

// MARK: - البيانات
// الويدجت بتعرف مكانها لوحدها: المدينة اللي اخترتها، بعدها بيانات التطبيق، بعدها مكان الموبايل، وآخر حل مدينة السادات.
private struct Source { let city: String; let tz: TimeZone; let all: [Prayer] }

private func compute(_ name: String, _ lat: Double, _ lon: Double, _ tz: String, _ m: String) -> Source {
    var out: [Prayer] = []
    for q in -1..<9 {
        out += PrayerMath.day(Date().addingTimeInterval(Double(q) * 86400), lat: lat, lon: lon, m: m).map { Prayer(key: $0.0, at: $0.1) }
    }
    out.sort { $0.at < $1.at }
    return Source(city: name, tz: TimeZone(identifier: tz) ?? .current, all: out)
}

private func shared() -> Source? {
    guard let s = AppGroup.defaults?.string(forKey: "times"),
          let d = s.data(using: .utf8),
          let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
          let l = o["l"] as? [[Any]] else { return nil }
    var out: [Prayer] = []
    for e in l where e.count == 2 {
        if let ms = (e[0] as? NSNumber)?.doubleValue, let k = e[1] as? String {
            out.append(Prayer(key: k, at: Date(timeIntervalSince1970: ms / 1000)))
        }
    }
    out.sort { $0.at < $1.at }
    guard out.contains(where: { $0.at > Date() }) else { return nil }
    return Source(city: (o["city"] as? String) ?? "", tz: .current, all: out)
}

private func located() -> Source? {
    let ud = UserDefaults.standard
    let m = CLLocationManager()
    if m.isAuthorizedForWidgetUpdates, let c = m.location?.coordinate {
        ud.set([c.latitude, c.longitude], forKey: "loc")
    }
    guard let p = ud.array(forKey: "loc") as? [Double], p.count == 2 else { return nil }
    let (c, km) = City.near(p[0], p[1])
    return compute(km < 45 ? c.ar : "موقعك الحالي", p[0], p[1], TimeZone.current.identifier, c.m)
}

private func load(_ id: String?) -> Source {
    if let id = id, let c = City.all.first(where: { $0.id == id }) { return compute(c.ar, c.lat, c.lon, c.tz, c.m) }
    if let s = shared() { return s }
    if let s = located() { return s }
    let c = City.sadat
    return compute(c.ar, c.lat, c.lon, c.tz, c.m)
}

private func entry(_ id: String?) -> PEntry { let s = load(id); return PEntry(date: Date(), city: s.city, tz: s.tz, all: s.all) }

private func makeTimeline(_ id: String?) -> Timeline<PEntry> {
    let s = load(id), now = Date()
    var L = [PEntry(date: now, city: s.city, tz: s.tz, all: s.all)]
    for p in s.all where p.at > now && L.count < 24 { L.append(PEntry(date: p.at, city: s.city, tz: s.tz, all: s.all)) }
    return Timeline(entries: L, policy: .after(now.addingTimeInterval(6 * 3600)))
}

// MARK: - اختيار المدينة من «تعديل الويدجت» (iOS 17)
@available(iOS 17.0, *)
struct CityEntity: AppEntity {
    let id: String
    let name: String
    static let auto = CityEntity(id: "auto", name: "تلقائي")
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "المدينة" }
    static var defaultQuery = CityQuery()
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    static let every = [auto] + City.all.map { CityEntity(id: $0.id, name: $0.ar) }
}

@available(iOS 17.0, *)
struct CityQuery: EntityStringQuery {
    func entities(for ids: [String]) async throws -> [CityEntity] { CityEntity.every.filter { ids.contains($0.id) } }
    func entities(matching s: String) async throws -> [CityEntity] { CityEntity.every.filter { $0.name.contains(s) || $0.id.localizedCaseInsensitiveContains(s) } }
    func suggestedEntities() async throws -> [CityEntity] { CityEntity.every }
    func defaultResult() async -> CityEntity? { .auto }
}

@available(iOS 17.0, *)
struct PickCity: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "مواقيت الصلاة" }
    static var description: IntentDescription { IntentDescription("اختار المدينة") }
    @Parameter(title: "المدينة") var city: CityEntity?
}

@available(iOS 17.0, *)
struct CityProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PEntry { sample }
    func snapshot(for i: PickCity, in context: Context) async -> PEntry { entry(i.city?.id) }
    func timeline(for i: PickCity, in context: Context) async -> Timeline<PEntry> { makeTimeline(i.city?.id) }
}


private let sample: PEntry = { let c = City.sadat, s = compute(c.ar, c.lat, c.lon, c.tz, c.m); return PEntry(date: Date(), city: s.city, tz: s.tz, all: s.all) }()

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PEntry { sample }
    func getSnapshot(in context: Context, completion: @escaping (PEntry) -> Void) { completion(entry(nil)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PEntry>) -> Void) { completion(makeTimeline(nil)) }
}

// MARK: - الشكل
private let gold = Color(red: 0.96, green: 0.81, blue: 0.63)
private let ivory = Color(red: 0.99, green: 0.96, blue: 0.92)
private let sky = LinearGradient(colors: [Color(red: 0.05, green: 0.09, blue: 0.16), Color(red: 0.11, green: 0.17, blue: 0.29), Color(red: 0.33, green: 0.27, blue: 0.29)], startPoint: .top, endPoint: .bottom)

private extension View {
    /// iOS 17 بيطلب الخلفية بالطريقة دي، ومن غيرها الويدجت مش بترسم محتواها
    @ViewBuilder func skyBackground() -> some View {
        if #available(iOS 17.0, *) { containerBackground(for: .widget) { sky } } else { background(sky) }
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: PEntry

    private func hm(_ d: Date, half: Bool = true) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_EG"); f.timeZone = e.tz; f.dateFormat = half ? "h:mm a" : "h:mm"
        return f.string(from: d)
    }

    var body: some View {
        Group {
            if let n = e.next { if family == .systemMedium { medium(n) } else { small(n) } }
            else { Text("افتح أفق لتحديث المواقيت").font(.footnote).foregroundColor(gold).multilineTextAlignment(.center).padding() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_EG"))
        .skyBackground()
    }

    private func left(_ n: Prayer, _ size: CGFloat) -> some View {
        Text(n.at, style: .timer).font(.system(size: size, weight: .medium, design: .rounded).monospacedDigit())
            .foregroundColor(Color(red: 1, green: 0.87, blue: 0.68)).lineLimit(1).minimumScaleFactor(0.7)
    }

    private func small(_ n: Prayer) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(e.city).font(.system(size: 12.5)).foregroundColor(ivory.opacity(0.72)).lineLimit(1)
            Spacer(minLength: 0)
            Text(names[n.key] ?? "").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(gold)
            Text(hm(n.at)).font(.system(size: 17, weight: .semibold, design: .rounded)).foregroundColor(ivory)
            Spacer(minLength: 0)
            left(n, 19).multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
    }

    private func medium(_ n: Prayer) -> some View {
        VStack(spacing: 11) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(e.city).font(.system(size: 12.5)).foregroundColor(ivory.opacity(0.72)).lineLimit(1)
                    Text(names[n.key] ?? "").font(.system(size: 27, weight: .bold, design: .rounded)).foregroundColor(gold)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    left(n, 25).multilineTextAlignment(.trailing)
                    Text("الأذان \(hm(n.at))").font(.system(size: 13)).foregroundColor(ivory.opacity(0.8))
                }
            }
            HStack(spacing: 4) {
                ForEach(Array(e.today.enumerated()), id: \.offset) { _, p in
                    let on = p.at == n.at, past = p.at <= e.date
                    VStack(spacing: 3) {
                        Text(names[p.key] ?? "").font(.system(size: 12.5)).foregroundColor(gold)
                        Text(hm(p.at, half: false)).font(.system(size: 14.5, weight: .semibold, design: .rounded)).foregroundColor(ivory)
                    }
                    .opacity(past ? 0.5 : 1)
                    .frame(maxWidth: .infinity).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(on ? gold.opacity(0.2) : .clear))
                    .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(on ? gold.opacity(0.55) : .clear, lineWidth: 1))
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }
}

// MARK: - شاشة القفل (iOS 16 وأحدث)
private let icons: [String: String] = ["f": "sunrise", "d": "sun.max", "a": "sun.min", "m": "sunset", "i": "moon.stars"]

@available(iOS 16.0, *)
struct LockView: View {
    @Environment(\.widgetFamily) var family
    let e: PEntry
    /// الشكل التاني: الصلاة اللي فاتت «منذ» والجاية «بعد»
    var two = false

    private func hm(_ d: Date, _ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_EG"); f.timeZone = e.tz; f.dateFormat = format
        return f.string(from: d)
    }

    var body: some View {
        content
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "ar_EG"))
            .clearBackground()
    }

    @ViewBuilder private var content: some View {
        if let n = e.next {
            if family == .accessoryInline {
                Label("\(names[n.key] ?? "") \(hm(n.at, "h:mm a"))", systemImage: icons[n.key] ?? "clock")
            } else if family == .accessoryCircular {
                circle(n)
            } else if two {
                VStack(spacing: 7) {
                    if let l = e.last { row(l, "منذ").opacity(0.75) }
                    row(n, "بعد")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                next(n)
            }
        } else {
            Text("افتح أفق").font(.headline)
        }
    }

    private func next(_ n: Prayer) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: icons[n.key] ?? "clock").font(.system(size: 13, weight: .medium))
                Text("\(names[n.key] ?? "") بعد").font(.system(size: 15, weight: .semibold))
            }
            .widgetAccentable()
            Text(n.at, style: .timer).font(.system(size: 25, weight: .semibold, design: .rounded).monospacedDigit())
                .multilineTextAlignment(.leading).lineLimit(1).minimumScaleFactor(0.7)
            Text(hm(n.at, "h:mm a")).font(.system(size: 13, weight: .medium)).opacity(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func row(_ p: Prayer, _ word: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icons[p.key] ?? "clock").font(.system(size: 14, weight: .medium)).frame(width: 20)
            Text("\(names[p.key] ?? "") \(word)").font(.system(size: 15, weight: .semibold)).lineLimit(1).fixedSize()
            Spacer(minLength: 4)
            Text(p.at, style: .timer).font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
                .multilineTextAlignment(.trailing).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private func circle(_ n: Prayer) -> some View {
        ZStack {
            AccessoryWidgetBackground()
            ProgressView(timerInterval: (e.last?.at ?? e.date)...n.at, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                .progressViewStyle(.circular).widgetAccentable()
            VStack(spacing: 0) {
                Text(names[n.key] ?? "").font(.system(size: 12, weight: .semibold))
                Text(hm(n.at, "h:mm")).font(.system(size: 15, weight: .bold, design: .rounded))
            }
            .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 9)
        }
    }
}

private extension View {
    @ViewBuilder func clearBackground() -> some View {
        if #available(iOS 17.0, *) { containerBackground(for: .widget) { Color.clear } } else { self }
    }
}

/// بيختار شكل الشاشة الرئيسية أو شاشة القفل حسب مكان الويدجت
struct AnyWidgetView: View {
    @Environment(\.widgetFamily) var family
    let e: PEntry
    var body: some View {
        if #available(iOS 16.0, *), [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(family) { LockView(e: e) } else { WidgetView(e: e) }
    }
}

private var families: [WidgetFamily] {
    if #available(iOS 16.0, *) { return [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline] }
    return [.systemSmall, .systemMedium]
}

struct OldWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OfoqPrayer", provider: Provider()) { AnyWidgetView(e: $0) }
            .configurationDisplayName("مواقيت الصلاة").description("الصلاة الجاية والعدّاد ومواقيت اليوم")
            .supportedFamilies(families).contentMarginsDisabled()
    }
}

@available(iOS 16.0, *)
struct OldTwoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OfoqTwo", provider: Provider()) { LockView(e: $0, two: true) }
            .configurationDisplayName("اللي فاتت والجاية").description("الصلاة اللي فاتت من إمتى، والجاية بعد قد إيه")
            .supportedFamilies([.accessoryRectangular]).contentMarginsDisabled()
    }
}

@available(iOS 17.0, *)
struct CityWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "OfoqPrayer", intent: PickCity.self, provider: CityProvider()) { AnyWidgetView(e: $0) }
            .configurationDisplayName("مواقيت الصلاة").description("الصلاة الجاية والعدّاد ومواقيت اليوم")
            .supportedFamilies(families).contentMarginsDisabled()
    }
}

@available(iOS 17.0, *)
struct CityTwoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "OfoqTwo", intent: PickCity.self, provider: CityProvider()) { LockView(e: $0, two: true) }
            .configurationDisplayName("اللي فاتت والجاية").description("الصلاة اللي فاتت من إمتى، والجاية بعد قد إيه")
            .supportedFamilies([.accessoryRectangular]).contentMarginsDisabled()
    }
}

@available(iOS 17.0, *)
struct Bundle17: WidgetBundle { var body: some Widget { CityWidget(); CityTwoWidget() } }

@available(iOS 16.0, *)
struct Bundle16: WidgetBundle { var body: some Widget { OldWidget(); OldTwoWidget() } }

@main
struct OfoqWidgets {
    static func main() {
        if #available(iOS 17.0, *) { Bundle17.main() } else if #available(iOS 16.0, *) { Bundle16.main() } else { OldWidget.main() }
    }
}
