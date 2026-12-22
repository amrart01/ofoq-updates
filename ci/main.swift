import SwiftUI
import WidgetKit
import CoreText

// يرسم الويدجت على صورة عشان نتأكد من الحسابات والشكل
MainActor.assumeIsolated {
    let out = CommandLine.arguments[1]
    for f in ["Lina-Medium", "Lina-SemiBold"] { print(f, CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: CommandLine.arguments[2] + "/" + f + ".ttf") as CFURL, .process, nil)) }
    @MainActor func shot(_ id: String?, _ medium: Bool, _ name: String) {
        let e = previewEntry(id)
        print(name, e.city, e.all.count, e.next.map { "\($0.key) \($0.at)" } ?? "none", "today", e.today.count, "entries", previewCount(id))
        let w: CGFloat = medium ? 364 : 170
        let v = WidgetView(e: e, forced: medium ? .systemMedium : .systemSmall).frame(width: w, height: 170)
            .background(Sky())
        let r = ImageRenderer(content: v); r.scale = 3
        if let d = r.uiImage?.pngData() { try? d.write(to: URL(fileURLWithPath: out + "/" + name + ".png")) } else { print("no image") }
    }
    @MainActor func lock(_ f: WidgetFamily, _ two: Bool, _ w: CGFloat, _ h: CGFloat, _ name: String) {
        let v = LockView(e: previewEntry(nil), forced: f, two: two).frame(width: w, height: h).foregroundColor(.white).padding(10).background(Color.gray)
        let r = ImageRenderer(content: v); r.scale = 3
        if let d = r.uiImage?.pngData() { try? d.write(to: URL(fileURLWithPath: out + "/" + name + ".png")) } else { print("no image", name) }
    }
    @MainActor func qib(_ f: WidgetFamily, _ w: CGFloat, _ name: String) {
        let e = previewEntry(nil); print("qibla", e.qibla ?? -1)
        let r = ImageRenderer(content: QiblaView(e: e, forced: f).frame(width: w, height: w).foregroundColor(.white).background(ZStack { if f == .systemSmall { Sky() } else { Color.gray } })); r.scale = 3
        if let d = r.uiImage?.pngData() { try? d.write(to: URL(fileURLWithPath: out + "/" + name + ".png")) }
    }
    qib(.systemSmall, 170, "qibla"); qib(.accessoryCircular, 72, "qcirc")
    shot(nil, false, "small"); shot(nil, true, "medium")
    lock(.accessoryRectangular, false, 160, 72, "rect"); lock(.accessoryRectangular, true, 160, 72, "two"); lock(.accessoryCircular, false, 72, 72, "circle"); lock(.accessoryInline, false, 230, 24, "inline")
}
