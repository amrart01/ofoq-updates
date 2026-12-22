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
    shot(nil, false, "small"); shot(nil, true, "medium"); shot("Cairo", true, "cairo")
}
