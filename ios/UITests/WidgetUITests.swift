import XCTest

/// بيفتح معرض الويدجت على الشاشة الرئيسية ويدوّر على ويدجت أفق ويضيفها
final class WidgetUITests: XCTestCase {
    func testWidgetInGallery() throws {
        let app = XCUIApplication(); app.launch(); sleep(6)
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<2 { if sb.alerts.buttons.count > 0 { sb.alerts.buttons.element(boundBy: 0).tap(); sleep(1) } }
        XCUIDevice.shared.press(.home); sleep(2); XCUIDevice.shared.press(.home); sleep(2)
        sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 2.5); sleep(2)
        let edit = sb.buttons["Edit"]
        if edit.waitForExistence(timeout: 5) { edit.tap(); sleep(1) }
        let add = sb.buttons["Add Widget"]
        XCTAssertTrue(add.waitForExistence(timeout: 5), "no Add Widget button"); add.tap(); sleep(4)
        let f = sb.searchFields.firstMatch
        XCTAssertTrue(f.waitForExistence(timeout: 8), "no gallery search"); f.tap(); sleep(1); f.typeText("أفق"); sleep(4)
        let hit = sb.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'أفق' AND elementType != 45")).allElementsBoundByIndex
        print("GALLERY-HITS \(hit.count) \(hit.prefix(6).map { "\($0.elementType.rawValue):\($0.label)" })")
        XCTAssertFalse(hit.isEmpty, "Ofoq is not in the widget gallery")
        hit.last?.tap(); sleep(4)
        let go = sb.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if go.waitForExistence(timeout: 5) { go.tap(); sleep(3) }
        XCUIDevice.shared.press(.home); sleep(12)
    }
}
