import SwiftUI
import WidgetKit

// يرسم الويدجت على صورة عشان نتأكد من الحسابات والشكل
MainActor.assumeIsolated {
    let out = CommandLine.arguments[1]
    @MainActor func shot(_ id: String?, _ medium: Bool, _ name: String) {
        let e = previewEntry(id)
        print(name, e.city, e.all.count, e.next.map { "\($0.key) \($0.at)" } ?? "none", "today", e.today.count, "entries", previewCount(id))
        let w: CGFloat = medium ? 338 : 158
        let v = WidgetView(e: e, forced: medium ? .systemMedium : .systemSmall).frame(width: w, height: 158)
            .background(LinearGradient(colors: [.black, .brown], startPoint: .top, endPoint: .bottom))
        let r = ImageRenderer(content: v); r.scale = 3
        if let d = r.uiImage?.pngData() { try? d.write(to: URL(fileURLWithPath: out + "/" + name + ".png")) } else { print("no image") }
    }
    @MainActor func lock(_ f: WidgetFamily, _ two: Bool, _ w: CGFloat, _ h: CGFloat, _ name: String) {
        let v = LockView(e: previewEntry(nil), forced: f, two: two).frame(width: w, height: h).foregroundColor(.white).padding(10).background(Color.gray)
        let r = ImageRenderer(content: v); r.scale = 3
        if let d = r.uiImage?.pngData() { try? d.write(to: URL(fileURLWithPath: out + "/" + name + ".png")) } else { print("no image", name) }
    }
    shot(nil, false, "small")
    lock(.accessoryRectangular, false, 160, 72, "rect"); lock(.accessoryRectangular, true, 160, 72, "two"); lock(.accessoryCircular, false, 72, 72, "circle"); lock(.accessoryInline, false, 230, 24, "inline")
}
