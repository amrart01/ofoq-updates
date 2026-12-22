import Foundation

/// حساب المواقيت جوه الويدجت لما بيانات التطبيق مش متاحة.
enum PrayerMath {
    static func day(_ date: Date, lat: Double, lon: Double, m: String = "E") -> [(String, Date)] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let start = cal.startOfDay(for: date)
        let r = Double.pi / 180
        let n = start.timeIntervalSince1970 / 86400 + 0.5 - lon / 360 - 10957.5
        let g = (357.529 + 0.98560028 * n) * r
        let q = 280.459 + 0.98564736 * n
        let l = (q + 1.915 * sin(g) + 0.020 * sin(2 * g)) * r
        let ob = (23.439 - 0.00000036 * n) * r
        let dec = asin(sin(ob) * sin(l))
        var ra = atan2(cos(ob) * sin(l), cos(l)) / r / 15
        ra = (ra + 24).truncatingRemainder(dividingBy: 24)
        var eq = (q / 15).truncatingRemainder(dividingBy: 24) - ra
        if eq > 12 { eq -= 24 }
        if eq < -12 { eq += 24 }
        let noon = 12 - lon / 15 - eq
        let f = lat * r
        func arc(_ alt: Double) -> Double {
            let c = (sin(alt) - sin(f) * sin(dec)) / (cos(f) * cos(dec))
            return acos(min(1, max(-1, c))) / r / 15
        }
        let asr = atan(1 / (1 + tan(abs(f - dec))))
        let k = City.methods[m] ?? (18, 17, nil)
        let mg = noon + arc(-0.833 * r)
        let h: [(String, Double)] = [
            ("f", noon - arc(-k.0 * r)), ("d", noon), ("a", noon + arc(asr)),
            ("m", mg), ("i", k.2.map { mg + $0 / 60 } ?? noon + arc(-k.1 * r))
        ]
        return h.map { ($0.0, start.addingTimeInterval(($0.1 * 60).rounded() * 60)) }
    }
}
