#if !STORE
import Foundation
import CryptoKit

/// تحديث ملفات الويب من جوه التطبيق (نفس فكرة أندرويد): index.html والأصوات بس
enum Updater {
    static let fm = FileManager.default
    static var dir: URL {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("webupdate", isDirectory: true)
    }

    /// لو النسخة المثبتة أحدث من التحديث المحفوظ، امسح التحديث القديم
    static func purgeIfStale() {
        let bundle = Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0") ?? 0
        let saved = UserDefaults.standard.integer(forKey: "webCode")
        if saved < bundle {
            try? fm.removeItem(at: dir)
            UserDefaults.standard.set(bundle, forKey: "webCode")
        }
    }

    private static func get(_ url: URL) -> Data? {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 40)
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        let sem = DispatchSemaphore(value: 0)
        var out: Data?
        URLSession.shared.dataTask(with: req) { d, r, _ in
            if let h = r as? HTTPURLResponse, h.statusCode == 200 { out = d }
            sem.signal()
        }.resume()
        sem.wait()
        return out
    }

    private static func manifest(_ base: String) -> ([String: Any], String)? {
        guard let u = URL(string: base + "version.json?t=\(Int(Date().timeIntervalSince1970))"),
              let d = get(u),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let s = String(data: d, encoding: .utf8) else { return nil }
        return (o, s)
    }

    static func check(base: String, done: @escaping (String) -> Void) {
        DispatchQueue.global().async {
            if let (_, s) = manifest(base) { done("{\"ok\":true,\"type\":\"check\",\"m\":\(s)}") }
            else { done("{\"ok\":false}") }
        }
    }

    static func apply(base: String, done: @escaping (String) -> Void) {
        DispatchQueue.global().async {
            guard let (m, _) = manifest(base), let files = m["files"] as? [[String: Any]] else { done("{\"ok\":false}"); return }
            let stage = fm.temporaryDirectory.appendingPathComponent("ofoq-stage-\(UUID().uuidString)")
            try? fm.createDirectory(at: stage, withIntermediateDirectories: true)
            for f in files {
                guard let p = f["p"] as? String, let h = f["h"] as? String, !p.contains(".."),
                      let u = URL(string: base + p), let d = get(u) else { done("{\"ok\":false}"); return }
                let hex = SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined()
                if hex != h { done("{\"ok\":false}"); return }
                let dest = stage.appendingPathComponent(p)
                try? fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
                do { try d.write(to: dest) } catch { done("{\"ok\":false}"); return }
            }
            try? fm.createDirectory(at: dir.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? fm.removeItem(at: dir)
            do { try fm.moveItem(at: stage, to: dir) } catch { done("{\"ok\":false}"); return }
            UserDefaults.standard.set((m["code"] as? NSNumber)?.intValue ?? 0, forKey: "webCode")
            done("{\"ok\":true,\"type\":\"apply\"}")
        }
    }
}
#endif
