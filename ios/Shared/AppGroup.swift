import Foundation

/// المساحة المشتركة بين التطبيق والويدجت.
/// برامج التثبيت الجانبي ممكن تغيّر اسم المجموعة وقت التوقيع، فبنقرا الاسم الفعلي من ملف التوقيع.
enum AppGroup {
    static let id: String? = {
        let fm = FileManager.default
        return (signed() + ["group.app.ofoq.adhkar"]).first { fm.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil }
    }()

    static var defaults: UserDefaults? { id.flatMap { UserDefaults(suiteName: $0) } }

    private static func signed() -> [String] {
        guard let u = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let d = try? Data(contentsOf: u),
              let a = d.range(of: Data("<?xml".utf8)),
              let b = d.range(of: Data("</plist>".utf8), in: a.lowerBound..<d.endIndex),
              let p = try? PropertyListSerialization.propertyList(from: d.subdata(in: a.lowerBound..<b.upperBound), format: nil) as? [String: Any],
              let e = p["Entitlements"] as? [String: Any],
              let g = e["com.apple.security.application-groups"] as? [String] else { return [] }
        return g.sorted { x, _ in x.contains("ofoq") }
    }
}
