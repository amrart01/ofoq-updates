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
    var hijri = ""
    /// اتجاه القبلة من الشمال الحقيقي بالدرجات
    var qibla: Int?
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
private struct Source {
    let city: String, tz: TimeZone, all: [Prayer]
    /// التاريخ الهجري زي ما التطبيق بيعرضه، لو قدرنا نوصل لبياناته
    var days: [(Date, String)] = []
    var qibla: Int?

    func entry(_ d: Date, _ shift: Int) -> PEntry {
        let h = (shift == 0 ? days.last { $0.0 <= d }?.1 : nil) ?? hijri(d, tz, shift)
        return PEntry(date: d, city: city, tz: tz, all: all, hijri: h, qibla: qibla)
    }
}

private let months = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]

private func digits(_ n: Int) -> String {
    String(String(n).map { c in c.wholeNumberValue.map { Character(UnicodeScalar(0x660 + $0)!) } ?? c })
}

private func hijri(_ d: Date, _ tz: TimeZone, _ shift: Int) -> String {
    var c = Calendar(identifier: .islamicUmmAlQura); c.timeZone = tz
    let p = c.dateComponents([.day, .month, .year], from: d.addingTimeInterval(Double(shift) * 86400))
    guard let day = p.day, let m = p.month, let y = p.year, (1...12).contains(m) else { return "" }
    return "\(digits(day)) \(months[m - 1]) \(digits(y))"
}

private func compute(_ name: String, _ lat: Double, _ lon: Double, _ tz: String, _ m: String) -> Source {
    var out: [Prayer] = []
    for q in -1..<9 {
        out += PrayerMath.day(Date().addingTimeInterval(Double(q) * 86400), lat: lat, lon: lon, m: m).map { Prayer(key: $0.0, at: $0.1) }
    }
    out.sort { $0.at < $1.at }
    return Source(city: name, tz: TimeZone(identifier: tz) ?? .current, all: out, qibla: Qibla.from(lat, lon))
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
    let days = ((o["h"] as? [[Any]]) ?? []).compactMap { e -> (Date, String)? in
        guard e.count == 2, let ms = (e[0] as? NSNumber)?.doubleValue, let t = e[1] as? String else { return nil }
        return (Date(timeIntervalSince1970: ms / 1000), t)
    }
    return Source(city: (o["city"] as? String) ?? "", tz: .current, all: out, days: days, qibla: (o["q"] as? NSNumber)?.intValue)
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

private func entry(_ id: String?, _ shift: Int = 0) -> PEntry { load(id).entry(Date(), shift) }

private func makeTimeline(_ id: String?, _ shift: Int = 0) -> Timeline<PEntry> {
    let s = load(id), now = Date()
    var cal = Calendar(identifier: .gregorian); cal.timeZone = s.tz
    var at: Set<Date> = [now, cal.startOfDay(for: now.addingTimeInterval(86400))]
    // خط اليوم بيتحرك كل تلت ساعة، والاسم بيتغير مع الأذان بالظبط
    for i in 1...36 { at.insert(now.addingTimeInterval(Double(i) * 1200)) }
    for p in s.all.filter({ $0.at > now }).prefix(16) { at.insert(p.at) }
    return Timeline(entries: at.sorted().map { s.entry($0, shift) }, policy: .after(now.addingTimeInterval(6 * 3600)))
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
    @Parameter(title: "تعديل التاريخ الهجري", default: 0, controlStyle: .stepper, inclusiveRange: (-2, 2)) var shift: Int
}

@available(iOS 17.0, *)
struct CityProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PEntry { sample }
    func snapshot(for i: PickCity, in context: Context) async -> PEntry { entry(i.city?.id, i.shift) }
    func timeline(for i: PickCity, in context: Context) async -> Timeline<PEntry> { makeTimeline(i.city?.id, i.shift) }
}


private let sample: PEntry = { let c = City.sadat; return compute(c.ar, c.lat, c.lon, c.tz, c.m).entry(Date(), 0) }()

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PEntry { sample }
    func getSnapshot(in context: Context, completion: @escaping (PEntry) -> Void) { completion(entry(nil)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PEntry>) -> Void) { completion(makeTimeline(nil)) }
}

// MARK: - الشكل
private let gold = Color(red: 0.96, green: 0.81, blue: 0.63)
private let amber = Color(red: 1, green: 0.875, blue: 0.68)
private let ivory = Color(red: 0.99, green: 0.965, blue: 0.92)

private func lina(_ size: CGFloat, _ bold: Bool = false) -> Font { .custom(bold ? "LinaroundW05-SemiBold" : "LinaroundW05-Medium", fixedSize: size) }

/// سماء الليل ونور هادي طالع من ناحية الأفق
struct Sky: View {
    private let glow = Color(red: 1, green: 0.745, blue: 0.47)
    var body: some View {
        ZStack {
            LinearGradient(stops: [
                .init(color: Color(red: 0.043, green: 0.082, blue: 0.149), location: 0),
                .init(color: Color(red: 0.078, green: 0.133, blue: 0.22), location: 0.48),
                .init(color: Color(red: 0.165, green: 0.192, blue: 0.282), location: 0.78),
                .init(color: Color(red: 0.294, green: 0.247, blue: 0.298), location: 1)
            ], startPoint: .top, endPoint: .bottom)
            GeometryReader { g in
                RadialGradient(stops: [.init(color: glow.opacity(0.4), location: 0), .init(color: glow.opacity(0.13), location: 0.5), .init(color: glow.opacity(0), location: 1)], center: .init(x: 0.5, y: 1.08), startRadius: 0, endRadius: 130)
            }
        }
    }
}

private extension View {
    /// iOS 17 بيطلب الخلفية بالطريقة دي، ومن غيرها الويدجت مش بترسم محتواها
    @ViewBuilder func skyBackground() -> some View {
        if #available(iOS 17.0, *) { containerBackground(for: .widget) { Sky() } } else { background(Sky()) }
    }

    @ViewBuilder func accent() -> some View {
        if #available(iOS 16.0, *) { widgetAccentable() } else { self }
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
            else { Text("افتح أفق لتحديث المواقيت").font(lina(15)).foregroundColor(gold).multilineTextAlignment(.center).padding() }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_EG"))
        .skyBackground()
    }

    private func left(_ n: Prayer, _ size: CGFloat) -> some View {
        Text(n.at, style: .timer).font(lina(size).monospacedDigit()).foregroundColor(amber).minimumScaleFactor(0.6).accent()
    }

    private func small(_ n: Prayer) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text(e.hijri).font(lina(13)).foregroundColor(gold).minimumScaleFactor(0.7)
                Spacer(minLength: 2)
                if let q = e.qibla { QiblaChip(deg: q, word: false) }
            }
            Spacer(minLength: 0)
            Text(names[n.key] ?? "").font(lina(33, true)).foregroundColor(ivory)
            Text("الأذان \(hm(n.at))").font(lina(13)).foregroundColor(ivory.opacity(0.7)).padding(.top, 1)
            Spacer(minLength: 0)
            left(n, 25).multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 17).padding(.vertical, 15)
    }

    private func medium(_ n: Prayer) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(e.hijri).foregroundColor(gold)
                Spacer(minLength: 8)
                Text(e.city).foregroundColor(ivory.opacity(0.62))
                if let q = e.qibla { Link(destination: Qibla.link) { QiblaChip(deg: q, word: true) }.padding(.leading, 6) }
            }
            .font(lina(13))
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(names[n.key] ?? "").font(lina(33, true)).foregroundColor(ivory).fixedSize()
                Text(hm(n.at)).font(lina(13)).foregroundColor(ivory.opacity(0.7)).fixedSize()
                Spacer(minLength: 0)
                left(n, 31).multilineTextAlignment(.trailing)
            }
            Spacer(minLength: 0)
            horizon(n)
        }
        .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 13)
    }

    /// خط الأفق: خمس نقط، والخط الدهبي واصل لحد دلوقتي
    private func horizon(_ n: Prayer) -> some View {
        let t = e.today, c = CGFloat(max(1, t.count))
        return VStack(spacing: 7) {
            GeometryReader { g in
                let w = g.size.width, y = g.size.height / 2, step = w / c
                Path { p in p.move(to: CGPoint(x: step / 2, y: y)); p.addLine(to: CGPoint(x: w - step / 2, y: y)) }
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
                Path { p in p.move(to: CGPoint(x: step / 2, y: y)); p.addLine(to: CGPoint(x: step / 2 + step * done, y: y)) }
                    .stroke(LinearGradient(colors: [gold.opacity(0.35), gold], startPoint: .leading, endPoint: .trailing), lineWidth: 1.5)
                ForEach(Array(t.enumerated()), id: \.offset) { i, p in
                    dot(p.at == n.at, p.at <= e.date).position(x: step * (CGFloat(i) + 0.5), y: y)
                }
            }
            .frame(height: 16).accent()
            HStack(spacing: 0) {
                ForEach(Array(t.enumerated()), id: \.offset) { _, p in
                    VStack(spacing: 1) {
                        Text(names[p.key] ?? "").font(lina(12.5))
                        Text(hm(p.at, half: false)).font(lina(14.5, true))
                    }
                    .foregroundColor(p.at == n.at ? amber : ivory).opacity(p.at <= e.date ? 0.5 : 1)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    /// قد إيه عدّى من خط اليوم، بعدد المسافات بين الصلوات
    private var done: CGFloat {
        let t = e.today
        guard let i = t.lastIndex(where: { $0.at <= e.date }) else { return 0 }
        guard i + 1 < t.count else { return CGFloat(i) }
        return CGFloat(i) + CGFloat(e.date.timeIntervalSince(t[i].at) / t[i + 1].at.timeIntervalSince(t[i].at))
    }

    @ViewBuilder private func dot(_ on: Bool, _ past: Bool) -> some View {
        if on {
            Circle().fill(Color(red: 1, green: 0.953, blue: 0.863)).frame(width: 7.5, height: 7.5)
                .background(Circle().fill(amber.opacity(0.28)).frame(width: 15.5, height: 15.5))
                .background(RadialGradient(colors: [Color(red: 1, green: 0.745, blue: 0.43).opacity(0.6), .clear], center: .center, startRadius: 3, endRadius: 17).frame(width: 34, height: 34))
        } else {
            Circle().fill(past ? Color(red: 0.62, green: 0.55, blue: 0.47) : Color(red: 0.27, green: 0.32, blue: 0.42)).frame(width: 7, height: 7)
        }
    }
}

// MARK: - القبلة
enum Qibla {
    static let link = URL(string: "ofoqapp://qibla")!
    static let sides = ["الشمال", "الشمال الشرقي", "الشرق", "الجنوب الشرقي", "الجنوب", "الجنوب الغربي", "الغرب", "الشمال الغربي"]

    static func from(_ lat: Double, _ lon: Double) -> Int {
        let r = Double.pi / 180, d = (39.8262 - lon) * r, b = 21.4225 * r, a = lat * r
        let v = atan2(sin(d) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(d)) / r
        return Int(((v + 360).truncatingRemainder(dividingBy: 360)).rounded()) % 360
    }
    static func text(_ deg: Int) -> String { "\u{200F}" + digits(deg) + "°" }
}

/// راس السهم، بيشاور لفوق قبل التدوير
struct ArrowHead: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY - r.height * 0.22)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath()
        }
    }
}

struct QiblaChip: View {
    let deg: Int
    let word: Bool
    var body: some View {
        HStack(spacing: 4) {
            ZStack {
                Circle().stroke(gold.opacity(0.45), lineWidth: 1.2)
                ArrowHead().fill(amber).frame(width: 7, height: 9.5).rotationEffect(.degrees(Double(deg)))
            }
            .frame(width: 16.5, height: 16.5).environment(\.layoutDirection, .leftToRight)
            Text((word ? "القبلة " : "") + Qibla.text(deg)).font(lina(13, true)).foregroundColor(amber).fixedSize()
        }
    }
}

struct Cube: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let q = r.height * 0.22
            p.move(to: CGPoint(x: r.minX, y: r.minY + q)); p.addLine(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY + q))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - q)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY - q)); p.closeSubpath()
        }
    }
}

struct Belt: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in p.move(to: CGPoint(x: r.minX, y: r.height * 0.42)); p.addLine(to: CGPoint(x: r.midX, y: r.height * 0.64)); p.addLine(to: CGPoint(x: r.maxX, y: r.height * 0.42)) }
    }
}

/// قرص ثابت: الشمال فوق والكعبة في اتجاهها. البوصلة الحية جوه التطبيق.
struct QiblaDial: View {
    let deg: Int
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height), c = CGPoint(x: g.size.width / 2, y: g.size.height / 2), r = s / 2 - 10
            ZStack {
                ForEach(0..<36, id: \.self) { i in
                    let big = i % 9 == 0
                    Capsule().fill(ivory.opacity(big ? 0.8 : 0.3)).frame(width: big ? 2 : 1.2, height: big ? 7 : 4.5)
                        .offset(y: -r + (big ? 3.5 : 2.25)).rotationEffect(.degrees(Double(i) * 10))
                }
                Text("ش").font(lina(12, true)).foregroundColor(Color(red: 0.93, green: 0.54, blue: 0.39)).offset(y: -r + 16)
                ZStack {
                    Capsule().fill(gold.opacity(0.6)).frame(width: 2.4, height: r * 0.5).offset(y: -r * 0.25)
                    ArrowHead().fill(amber).frame(width: 12, height: 15).offset(y: -r * 0.6)
                    ZStack {
                        Circle().fill(gold)
                        Cube().fill(Color(red: 0.09, green: 0.075, blue: 0.06)).frame(width: 10, height: 12)
                        Belt().stroke(Color(red: 0.91, green: 0.7, blue: 0.37), lineWidth: 1.4).frame(width: 10, height: 12)
                    }
                    .frame(width: 21, height: 21).rotationEffect(.degrees(-Double(deg))).offset(y: -r)
                }
                .rotationEffect(.degrees(Double(deg)))
                Circle().fill(Color(red: 0.08, green: 0.13, blue: 0.23)).frame(width: 7, height: 7).overlay(Circle().stroke(gold, lineWidth: 2))
            }
            .position(c)
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct QiblaView: View {
    @Environment(\.widgetFamily) var family
    let e: PEntry

    var body: some View {
        content.environment(\.layoutDirection, .rightToLeft).widgetURL(Qibla.link)
    }

    @ViewBuilder private var content: some View {
        if #available(iOS 16.0, *), family == .accessoryCircular { circle.clearBackground() } else { home.skyBackground() }
    }

    private var home: some View {
        VStack(spacing: 1) {
            QiblaDial(deg: e.qibla ?? 0)
            Text("القبلة " + Qibla.text(e.qibla ?? 0)).font(lina(16, true)).foregroundColor(ivory)
            Text(Qibla.sides[Int((Double(e.qibla ?? 0) / 45).rounded()) % 8]).font(lina(12.5)).foregroundColor(ivory.opacity(0.7))
        }
        .lineLimit(1).padding(.top, 8).padding(.bottom, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @available(iOS 16.0, *)
    private var circle: some View {
        ZStack {
            AccessoryWidgetBackground()
            ZStack {
                Circle().stroke(Color.white.opacity(0.25), lineWidth: 2.5)
                Capsule().fill(Color.white).frame(width: 2.5, height: 7).offset(y: -24)
                ArrowHead().fill(Color.white).frame(width: 11, height: 13).offset(y: -22).rotationEffect(.degrees(Double(e.qibla ?? 0))).widgetAccentable()
            }
            .padding(3).environment(\.layoutDirection, .leftToRight)
            Text(Qibla.text(e.qibla ?? 0)).font(lina(13, true)).lineLimit(1)
        }
    }
}

private var qiblaFamilies: [WidgetFamily] {
    if #available(iOS 16.0, *) { return [.systemSmall, .accessoryCircular] }
    return [.systemSmall]
}

struct OldQiblaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OfoqQibla", provider: Provider()) { QiblaView(e: $0) }
            .configurationDisplayName("اتجاه القبلة").description("اتجاه القبلة من مكانك، والضغط بيفتح البوصلة")
            .supportedFamilies(qiblaFamilies).contentMarginsDisabled()
    }
}

@available(iOS 17.0, *)
struct CityQiblaWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "OfoqQibla", intent: PickCity.self, provider: CityProvider()) { QiblaView(e: $0) }
            .configurationDisplayName("اتجاه القبلة").description("اتجاه القبلة من مكانك، والضغط بيفتح البوصلة")
            .supportedFamilies(qiblaFamilies).contentMarginsDisabled()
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
                Label(line(n, hm(n.at, "h:mm a")), systemImage: icons[n.key] ?? "clock")
            } else if family == .accessoryCircular {
                circle(n)
            } else if two {
                // العدّاد جنب الاسم على طول، والصفين على نفس العمود
                Grid(alignment: .leading, horizontalSpacing: 9, verticalSpacing: 7) {
                    if let l = e.last { row(l, "منذ").opacity(0.75) }
                    row(n, "بعد")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                next(n)
            }
        } else {
            Text("افتح أفق").font(.headline)
        }
    }

    /// نص عادي عشان ترتيب الكلام يفضل من اليمين للشمال
    private func line(_ p: Prayer, _ word: String) -> String { (names[p.key] ?? "") + " " + word }

    /// قد إيه عدّى من الوقت بين الصلاتين
    private func gone(_ n: Prayer) -> CGFloat {
        guard let a = e.last?.at else { return 0 }
        return CGFloat(min(1, max(0.02, e.date.timeIntervalSince(a) / n.at.timeIntervalSince(a))))
    }

    private func next(_ n: Prayer) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: icons[n.key] ?? "clock").font(.system(size: 13, weight: .medium))
                Text(line(n, "بعد")).font(lina(15.5, true))
            }
            .widgetAccentable()
            Text(n.at, style: .timer).font(lina(26, true).monospacedDigit())
                .multilineTextAlignment(.leading).lineLimit(1).minimumScaleFactor(0.7)
            Text(hm(n.at, "h:mm a")).font(lina(13)).opacity(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func row(_ p: Prayer, _ word: String) -> some View {
        GridRow {
            HStack(spacing: 6) {
                Image(systemName: icons[p.key] ?? "clock").font(.system(size: 14, weight: .medium)).frame(width: 20)
                Text(line(p, word)).font(lina(15.5, true)).lineLimit(1).fixedSize()
            }
            Text(p.at, style: .timer).font(lina(16, true).monospacedDigit())
                .multilineTextAlignment(.leading).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private func circle(_ n: Prayer) -> some View {
        ZStack {
            AccessoryWidgetBackground()
            // الدايرة بتبدأ من فوق، فلازم تفضل من غير انعكاس العربي
            ZStack {
                Circle().stroke(Color.white.opacity(0.25), lineWidth: 4)
                Circle().trim(from: 0, to: gone(n)).stroke(Color.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90)).widgetAccentable()
            }
            .padding(3).environment(\.layoutDirection, .leftToRight)
            VStack(spacing: 0) {
                Text(names[n.key] ?? "").font(lina(12.5))
                Text(hm(n.at, "h:mm")).font(lina(16, true))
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
struct Bundle17: WidgetBundle { var body: some Widget { CityWidget(); CityTwoWidget(); CityQiblaWidget() } }

@available(iOS 16.0, *)
struct Bundle16: WidgetBundle { var body: some Widget { OldWidget(); OldTwoWidget(); OldQiblaWidget() } }

struct Bundle15: WidgetBundle { var body: some Widget { OldWidget(); OldQiblaWidget() } }

@main
struct OfoqWidgets {
    static func main() {
        if #available(iOS 17.0, *) { Bundle17.main() } else if #available(iOS 16.0, *) { Bundle16.main() } else { Bundle15.main() }
    }
}
