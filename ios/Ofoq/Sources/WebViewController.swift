import UIKit
import WebKit
import AVFoundation
import CoreLocation
import CoreMotion

final class WebViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate, CLLocationManagerDelegate {
    private var web: WKWebView!
    private let impact = UIImpactFeedbackGenerator(style: .light)
    private let loc = CLLocationManager()
    private let motion = CMMotionManager()
    private var pointing = false
    private var heading: CLHeading?
    /// الصفحة اللي الويدجت طلبت تفتحها قبل ما التطبيق يخلص تحميل
    private var pending: String?
    private var ready = false

    /// نسخة المتجر مفيهاش تحديث من بره المتجر
    #if STORE
    private let updates = ""
    #else
    private let updates = """
    (function(){
      var P=function(o){try{window.webkit.messageHandlers.ofoq.postMessage(o);}catch(e){}}, N=window.OfoqNative;
      N.checkUpdate=function(u){P({m:'chk',v:String(u)});};
      N.applyUpdate=function(u){P({m:'app',v:String(u)});};
      N.nativeCode=function(){return 99;};
    })();
    """
    #endif

    private let shim = """
    (function(){
      document.documentElement.classList.add('ios-native');
      var P=function(o){try{window.webkit.messageHandlers.ofoq.postMessage(o);}catch(e){}};
      window.OfoqNative={
        ask:function(){P({m:'ask'});}, askExact:function(){},
        allowed:function(){return window.__ofoqAllowed===true;},
        setTone:function(t){P({m:'tone',v:String(t)});},
        setReminders:function(j){P({m:'rem',v:String(j)});},
        setAdhan:function(j){P({m:'adhan',v:String(j)});},
        setAdhanFile:function(){}, setVoice:function(){},
        testAdhan:function(){P({m:'test',a:1});}, test:function(k){P({m:'test',a:0,k:String(k)});},
        setFriday:function(s){}, setDone:function(d,m){}, takeMarks:function(d){return '';},
        share:function(t){P({m:'share',v:String(t)});},
        openUrl:function(u){P({m:'url',v:String(u)});},
        setTheme:function(d){P({m:'theme',v:d?'d':'n'});},
        setTimes:function(j){P({m:'times',v:String(j)});},
        compass:function(on){P({m:'cmp',v:on?'1':'0'});},
        notes:function(){return 2;}
      };
      navigator.vibrate=function(p){P({m:'haptic',v:(Array.isArray(p)&&p.length>1)?'p':'l'});return true;};
      var geo={
        getCurrentPosition:function(ok,err){window.__geo={ok:ok,err:err};P({m:'geo'});},
        watchPosition:function(ok,err){window.__geo={ok:ok,err:err};P({m:'geo'});return 1;},
        clearWatch:function(){}
      };
      try{Object.defineProperty(navigator,'geolocation',{value:geo,configurable:true});}catch(e){}
      window.__geoRes=function(a,o,c){var g=window.__geo;if(g&&g.ok)g.ok({coords:{latitude:a,longitude:o,accuracy:c},timestamp:Date.now()});};
      window.__geoErr=function(c){var g=window.__geo;if(g&&g.err)g.err({code:c||1,message:'location'});};
    })();
    """

    /// حالة الويدجت بعد التثبيت: بعض برامج التثبيت بتشيل الإضافات من التطبيق
    private var widgetState: String {
        let u = Bundle.main.builtInPlugInsURL?.appendingPathComponent("OfoqWidget.appex")
        guard let p = u?.path, FileManager.default.fileExists(atPath: p) else { return "gone" }
        return AppGroup.id == nil ? "alone" : "ok"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        #if !STORE
        Updater.purgeIfStale()
        #endif
        view.backgroundColor = bgColor(day: traitCollection.userInterfaceStyle != .dark)
        dayMode = traitCollection.userInterfaceStyle != .dark
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let webRoot = Bundle.main.bundleURL.appendingPathComponent("Web")
        cfg.setURLSchemeHandler(WebHandler(root: webRoot), forURLScheme: "ofoq")
        let uc = WKUserContentController()
        uc.addUserScript(WKUserScript(source: "window.__ofoqWidget='\(widgetState)';", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        uc.addUserScript(WKUserScript(source: shim + updates, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        uc.add(self, name: "ofoq")
        cfg.userContentController = uc

        web = WKWebView(frame: .zero, configuration: cfg)
        web.translatesAutoresizingMaskIntoConstraints = false
        web.isOpaque = false
        web.backgroundColor = view.backgroundColor
        web.scrollView.backgroundColor = view.backgroundColor
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.bounces = false
        lockZoom()
        web.navigationDelegate = self
        web.uiDelegate = self
        view.addSubview(web)
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        loc.delegate = self
        loc.desiredAccuracy = kCLLocationAccuracyBest
        loc.headingFilter = kCLHeadingFilterNone
        loc.headingOrientation = .portrait

        NotificationCenter.default.addObserver(self, selector: #selector(foreground), name: UIApplication.willEnterForegroundNotification, object: nil)
        Notifier.shared.refreshStatus {
            self.web.load(URLRequest(url: URL(string: "ofoq://app/index.html")!))
        }
    }

    private var dayMode = false
    private func bgColor(day: Bool) -> UIColor {
        day ? UIColor(red: 0.953, green: 0.929, blue: 0.890, alpha: 1) : UIColor(red: 0.06, green: 0.10, blue: 0.16, alpha: 1)
    }
    override var preferredStatusBarStyle: UIStatusBarStyle { dayMode ? .darkContent : .lightContent }

    @objc private func foreground() {
        Notifier.shared.refreshStatus {
            self.web.evaluateJavaScript("window.__ofoqAllowed=\(Notifier.shared.allowed);window.__ofoqSound=\(Notifier.shared.soundOn);if(window.ofoqAdhan)ofoqAdhan();")
            Notifier.shared.reschedule()
        }
    }

    /// مفيش زوم في التطبيق، لا بالدوسة المزدوجة ولا بصباعين
    private func lockZoom() {
        let s = web.scrollView
        s.minimumZoomScale = 1
        s.maximumZoomScale = 1
        s.pinchGestureRecognizer?.isEnabled = false
    }

    /// النظام ممكن يقفل عملية الصفحة لما الذاكرة تقل والتطبيق في الخلفية، من غير ده الشاشة بترجع فاضية
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        point(false)
        webView.load(URLRequest(url: URL(string: "ofoq://app/index.html")!))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        lockZoom()
        webView.evaluateJavaScript("window.__ofoqAllowed=\(Notifier.shared.allowed);window.__ofoqSound=\(Notifier.shared.soundOn);")
        // بعد ما الصفحة ترجع لآخر مكان كنت فيه
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { self.ready = true; self.openPending() }
    }

    func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let b = message.body as? [String: Any], let m = b["m"] as? String else { return }
        let v = b["v"] as? String ?? ""
        switch m {
        case "ask":
            Notifier.shared.ask { self.web.evaluateJavaScript("window.__ofoqAllowed=\(Notifier.shared.allowed);") }
        case "tone": Notifier.shared.setTone(v)
        case "rem": Notifier.shared.save(key: "rem", json: v)
        case "adhan": Notifier.shared.save(key: "adhan", json: v)
        case "test": Notifier.shared.test(adhan: (b["a"] as? Int ?? 0) == 1, kind: b["k"] as? String ?? "")
        case "share":
            let a = UIActivityViewController(activityItems: [v], applicationActivities: nil)
            a.popoverPresentationController?.sourceView = view
            present(a, animated: true)
        case "url":
            if let u = URL(string: v) { UIApplication.shared.open(u) }
        case "theme":
            dayMode = (v == "d")
            view.backgroundColor = bgColor(day: dayMode)
            web.backgroundColor = view.backgroundColor
            web.scrollView.backgroundColor = view.backgroundColor
            setNeedsStatusBarAppearanceUpdate()
        case "haptic":
            if v == "p" { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            else { impact.impactOccurred() }
        case "times":
            Notifier.shared.saveTimes(v)
        #if !STORE
        case "chk":
            Updater.check(base: v) { r in DispatchQueue.main.async { self.web.evaluateJavaScript("ofoqUpd(\(r))") } }
        case "app":
            Updater.apply(base: v) { r in
                DispatchQueue.main.async {
                    self.web.evaluateJavaScript("ofoqUpd(\(r))")
                    if r.contains("true") { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.web.load(URLRequest(url: URL(string: "ofoq://app/index.html")!)) } }
                }
            }
        #endif
        case "cmp": point(v == "1")
        case "geo":
            let st = loc.authorizationStatus
            if st == .denied || st == .restricted { web.evaluateJavaScript("__geoErr()"); return }
            if st == .notDetermined { loc.requestWhenInUseAuthorization() } else { loc.requestLocation() }
        default: break
        }
    }

    // الموقع
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let st = manager.authorizationStatus
        if st == .authorizedWhenInUse || st == .authorizedAlways { manager.requestLocation() }
        else if st == .denied || st == .restricted { web?.evaluateJavaScript("__geoErr()") }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let l = locations.last else { return }
        web.evaluateJavaScript("__geoRes(\(l.coordinate.latitude),\(l.coordinate.longitude),\(l.horizontalAccuracy))")
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        web.evaluateJavaScript("__geoErr(\((error as? CLError)?.code == .denied ? 1 : 2))")
    }

    // البوصلة: بتشتغل وشاشة القبلة مفتوحة بس. بنبعت الشمال المغناطيسي والصفحة بتصلّحه للشمال الحقيقي حسب المكان.
    private func point(_ on: Bool) {
        guard on else {
            pointing = false
            loc.stopUpdatingHeading()
            motion.stopDeviceMotionUpdates()
            return
        }
        guard CLLocationManager.headingAvailable() else {
            web.evaluateJavaScript("window.ofoqHead&&ofoqHead({none:1})")
            return
        }
        pointing = true
        heading = nil
        loc.startUpdatingHeading()
        guard motion.isDeviceMotionAvailable else { return }
        // حساس الدوران من غير مغناطيس: الصفحة بتكشف بيه غلط البوصلة وبتثبّت عليه الاتجاه بعد الضبط
        motion.deviceMotionUpdateInterval = 1.0 / 30
        motion.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] d, _ in
            if let self = self, let d = d { self.sendHeading(d) }
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        guard pointing else { return }
        heading = h
        if !motion.isDeviceMotionActive { sendHeading(nil) }
    }
    private func sendHeading(_ d: CMDeviceMotion?) {
        guard pointing, let h = heading else { return }
        var o = "h:\(h.magneticHeading),a:\(h.headingAccuracy)"
        let f = (h.x * h.x + h.y * h.y + h.z * h.z).squareRoot()
        if f > 1 { o += ",f:\(f)" }
        if let d = d {
            let g = d.gravity
            // yaw بيزيد عكس عقارب الساعة، والاتجاه بيزيد معاها
            o += ",g:\(-d.attitude.yaw * 180 / .pi),z:\(acos(min(1, max(-1, -g.z))) * 180 / .pi)"
            if f > 1 { o += ",i:\(asin(min(1, max(-1, (h.x * g.x + h.y * g.y + h.z * g.z) / f))) * 180 / .pi)" }
        }
        web.evaluateJavaScript("window.ofoqHead&&ofoqHead({\(o)})")
    }
    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { pointing }

    /// الويدجت بتفتح شاشة معينة: q القبلة
    func open(page: String) {
        pending = page
        openPending()
    }
    private func openPending() {
        guard ready, let p = pending else { return }
        pending = nil
        web.evaluateJavaScript("window.ofoqOpen&&ofoqOpen('\(p)')")
    }

    // الروابط الخارجية تتفتح في المتصفح
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let u = navigationAction.request.url, let s = u.scheme, s == "http" || s == "https" || s == "tel" || s == "mailto" || s == "whatsapp" {
            if navigationAction.navigationType == .linkActivated { UIApplication.shared.open(u); decisionHandler(.cancel); return }
        }
        decisionHandler(.allow)
    }
}
