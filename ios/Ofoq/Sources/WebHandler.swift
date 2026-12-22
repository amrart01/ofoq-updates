import Foundation
import WebKit

/// يخدم ملفات الويب من داخل التطبيق على ofoq://app/ مع دعم Range للصوت
final class WebHandler: NSObject, WKURLSchemeHandler {
    let root: URL
    init(root: URL) { self.root = root }
    private func locate(_ rel: String) -> URL {
        #if !STORE
        let u = Updater.dir.appendingPathComponent(rel)
        if FileManager.default.fileExists(atPath: u.path) { return u }
        #endif
        return root.appendingPathComponent(rel)
    }

    private func mime(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "json": return "application/json"
        case "mp3": return "audio/mpeg"
        case "png": return "image/png"
        case "woff2": return "font/woff2"
        default: return "application/octet-stream"
        }
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else { return }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let rel = String(path.dropFirst()).removingPercentEncoding ?? String(path.dropFirst())
        let file = locate(rel)
        guard !rel.contains(".."), let data = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            let r = HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: ["Access-Control-Allow-Origin": "*"])!
            urlSchemeTask.didReceive(r)
            urlSchemeTask.didReceive(Data())
            urlSchemeTask.didFinish()
            return
        }
        var status = 200
        var body = data
        var headers: [String: String] = [
            "Content-Type": mime(file.pathExtension),
            "Accept-Ranges": "bytes",
            "Access-Control-Allow-Origin": "*",
            "Cache-Control": "no-cache"
        ]
        let total = data.count
        if let range = urlSchemeTask.request.value(forHTTPHeaderField: "Range"), range.hasPrefix("bytes=") {
            let parts = range.dropFirst(6).split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
            var s = Int(parts.first ?? "") ?? 0
            var e = parts.count > 1 ? (Int(parts[1]) ?? total - 1) : total - 1
            if s >= total { s = 0 }
            if e >= total { e = total - 1 }
            if e < s { e = total - 1 }
            body = data.subdata(in: s..<(e + 1))
            status = 206
            headers["Content-Range"] = "bytes \(s)-\(e)/\(total)"
        }
        headers["Content-Length"] = String(body.count)
        let resp = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        urlSchemeTask.didReceive(resp)
        urlSchemeTask.didReceive(body)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
}
