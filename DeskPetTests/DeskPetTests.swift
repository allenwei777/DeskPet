import XCTest
@testable import DeskPet

final class MoodTests: XCTestCase {
    func testMoodFromBoundaries() {
        XCTAssertEqual(Mood.from(value: -10), .verySad)
        XCTAssertEqual(Mood.from(value: 0), .verySad)
        XCTAssertEqual(Mood.from(value: 19), .verySad)
        XCTAssertEqual(Mood.from(value: 19.9), .verySad)
        XCTAssertEqual(Mood.from(value: 20), .sad)
        XCTAssertEqual(Mood.from(value: 39), .sad)
        XCTAssertEqual(Mood.from(value: 40), .calm)
        XCTAssertEqual(Mood.from(value: 59), .calm)
        XCTAssertEqual(Mood.from(value: 60), .happy)
        XCTAssertEqual(Mood.from(value: 79), .happy)
        XCTAssertEqual(Mood.from(value: 80), .superHappy)
        XCTAssertEqual(Mood.from(value: 100), .superHappy)
        XCTAssertEqual(Mood.from(value: 130), .superHappy)
    }

    func testMidValueMapsBackToSameMood() {
        for mood in Mood.allCases {
            XCTAssertEqual(Mood.from(value: mood.midValue), mood)
        }
    }

    func testScheduledMoodForEveryWeekday() {
        let calendar = Calendar.current
        // 2026-12-14 is a Monday; 2026-12-14 ... 2026-12-20 covers Mon ... Sun
        let expected: [(day: Int, mood: Mood)] = [
            (14, .verySad),   // Monday
            (15, .sad),       // Tuesday
            (16, .calm),      // Wednesday
            (17, .happy),     // Thursday
            (18, .superHappy),// Friday
            (19, .superHappy),// Saturday
            (20, .happy),     // Sunday
        ]
        for item in expected {
            var comps = DateComponents()
            comps.year = 2026
            comps.month = 12
            comps.day = item.day
            comps.hour = 12
            let date = calendar.date(from: comps)!
            XCTAssertEqual(Mood.scheduled(for: date), item.mood, "day \(item.day)")
        }
    }
}

final class WindowPrefsTests: XCTestCase {
    private let visible = NSRect(x: 0, y: 64, width: 1440, height: 800)
    private let windowSize = NSSize(width: 200, height: 200)

    private func frame(x: CGFloat, y: CGFloat) -> NSRect {
        NSRect(x: x, y: y, width: windowSize.width, height: windowSize.height)
    }

    func testSnapToBottomWithinThreshold() {
        let result = WindowPrefs.snapPosition(frame: frame(x: 300, y: 80), visibleFrame: visible)
        XCTAssertEqual(result?.edge, .bottom)
        XCTAssertEqual(result?.origin, NSPoint(x: 300, y: 64))
    }

    func testSnapToTopWithinThreshold() {
        // visible top = 864; frame top = 844 -> 20pt away from top edge
        let result = WindowPrefs.snapPosition(frame: frame(x: 300, y: 644), visibleFrame: visible)
        XCTAssertEqual(result?.edge, .top)
        XCTAssertEqual(result?.origin, NSPoint(x: 300, y: 664))
    }

    func testDoesNotSnapInTheMiddle() {
        XCTAssertNil(WindowPrefs.snapPosition(frame: frame(x: 300, y: 400), visibleFrame: visible))
    }

    func testThresholdIsInclusive() {
        let bottom = WindowPrefs.snapPosition(frame: frame(x: 300, y: 64 + WindowPrefs.snapThreshold), visibleFrame: visible)
        XCTAssertEqual(bottom?.edge, .bottom)
        let beyond = WindowPrefs.snapPosition(frame: frame(x: 300, y: 64 + WindowPrefs.snapThreshold + 1), visibleFrame: visible)
        XCTAssertNil(beyond)
    }

    func testSnapsWhenDraggedPastBottomEdgeIntoDockArea() {
        // User drags the cat down over the Dock: window origin ends up below visibleFrame.minY (64).
        let result = WindowPrefs.snapPosition(frame: frame(x: 300, y: -40), visibleFrame: visible)
        XCTAssertEqual(result?.edge, .bottom)
        XCTAssertEqual(result?.origin, NSPoint(x: 300, y: 64))
    }

    func testSnapsWhenDraggedPastTopEdgeIntoMenuBarArea() {
        // User drags the cat up over the menu bar: window top ends up above visibleFrame.maxY (864).
        let result = WindowPrefs.snapPosition(frame: frame(x: 300, y: 780), visibleFrame: visible)
        XCTAssertEqual(result?.edge, .top)
        XCTAssertEqual(result?.origin, NSPoint(x: 300, y: 664))
    }

    func testDoesNotSnapWhenCompletelyBelowVisibleArea() {
        // Drop far below the visible area, beyond the threshold from the edge.
        XCTAssertNil(WindowPrefs.snapPosition(frame: frame(x: 300, y: -220), visibleFrame: visible))
    }

    func testHorizontalClampingForBottomSnap() {
        let left = WindowPrefs.originFor(edge: .bottom, frame: frame(x: -120, y: 70), visibleFrame: visible)
        XCTAssertEqual(left, NSPoint(x: 0, y: 64))
        let right = WindowPrefs.originFor(edge: .bottom, frame: frame(x: 1380, y: 70), visibleFrame: visible)
        XCTAssertEqual(right, NSPoint(x: 1240, y: 64))
    }

    func testSnapToLeftEdge() {
        let near = WindowPrefs.snapPosition(frame: frame(x: visible.minX + 20, y: 300), visibleFrame: visible)
        XCTAssertEqual(near?.edge, .left)
        XCTAssertEqual(near?.origin, NSPoint(x: 0, y: 300))
        // Dragged past the left edge
        let past = WindowPrefs.snapPosition(frame: frame(x: -40, y: 300), visibleFrame: visible)
        XCTAssertEqual(past?.edge, .left)
        XCTAssertEqual(past?.origin, NSPoint(x: 0, y: 300))
    }

    func testSnapToRightEdge() {
        let near = WindowPrefs.snapPosition(frame: frame(x: visible.maxX - 200 - 20, y: 300), visibleFrame: visible)
        XCTAssertEqual(near?.edge, .right)
        XCTAssertEqual(near?.origin, NSPoint(x: 1240, y: 300))
        // Dragged past the right edge
        let past = WindowPrefs.snapPosition(frame: frame(x: 1420, y: 300), visibleFrame: visible)
        XCTAssertEqual(past?.edge, .right)
        XCTAssertEqual(past?.origin, NSPoint(x: 1240, y: 300))
    }

    func testVerticalClampingForSideEdges() {
        let left = WindowPrefs.originFor(edge: .left, frame: frame(x: 10, y: 700), visibleFrame: visible)
        XCTAssertEqual(left, NSPoint(x: 0, y: 664))
        let right = WindowPrefs.originFor(edge: .right, frame: frame(x: 10, y: -50), visibleFrame: visible)
        XCTAssertEqual(right, NSPoint(x: 1240, y: 64))
    }

    func testOriginForEdgeUsesSecondDisplayCoordinates() {
        let second = NSRect(x: 2560, y: 128, width: 1728, height: 1085)
        let bottom = WindowPrefs.originFor(edge: .bottom, frame: frame(x: 2800, y: 140), visibleFrame: second)
        XCTAssertEqual(bottom, NSPoint(x: 2800, y: 128))
        let top = WindowPrefs.originFor(edge: .top, frame: frame(x: 4200, y: 1100), visibleFrame: second)
        XCTAssertEqual(top, NSPoint(x: 4088, y: 1013))
        let left = WindowPrefs.originFor(edge: .left, frame: frame(x: 2600, y: 500), visibleFrame: second)
        XCTAssertEqual(left, NSPoint(x: 2560, y: 500))
        let right = WindowPrefs.originFor(edge: .right, frame: frame(x: 4200, y: 500), visibleFrame: second)
        XCTAssertEqual(right, NSPoint(x: 4088, y: 500))
    }
}

final class WindowPrefsPersistenceTests: XCTestCase {
    private let keys = [
        "deskpet.window.scale",
        "deskpet.window.origin.x",
        "deskpet.window.origin.y",
        "deskpet.window.edgeSitting",
        "deskpet.window.seatEdge",
    ]

    private func snapshotDefaults() -> [String: Any?] {
        let d = UserDefaults.standard
        var snap: [String: Any?] = [:]
        for key in keys { snap[key] = d.object(forKey: key) }
        return snap
    }

    private func restoreDefaults(_ snap: [String: Any?]) {
        let d = UserDefaults.standard
        for (key, value) in snap {
            if let value { d.set(value, forKey: key) } else { d.removeObject(forKey: key) }
        }
    }

    func testScaleValidationAndPersistence() {
        let snap = snapshotDefaults()
        defer { restoreDefaults(snap) }
        WindowPrefs.saveScale(1.4)
        XCTAssertEqual(WindowPrefs.loadScale(), 1.4, accuracy: 0.0001)
        // Out-of-range values fall back to the default scale
        UserDefaults.standard.set(3.0, forKey: "deskpet.window.scale")
        XCTAssertEqual(WindowPrefs.loadScale(), WindowPrefs.defaultScale, accuracy: 0.0001)
        UserDefaults.standard.set(0.1, forKey: "deskpet.window.scale")
        XCTAssertEqual(WindowPrefs.loadScale(), WindowPrefs.defaultScale, accuracy: 0.0001)
    }

    func testOriginRoundTripAndOffScreenFallback() {
        let snap = snapshotDefaults()
        defer { restoreDefaults(snap) }
        let size = NSSize(width: 200, height: 200)
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let origin = NSPoint(x: visible.minX + 32, y: visible.minY + 32)
        WindowPrefs.saveOrigin(origin)
        XCTAssertEqual(WindowPrefs.loadOrigin(for: size), origin)
        // A saved origin far outside every display is rejected
        WindowPrefs.saveOrigin(NSPoint(x: -99999, y: -99999))
        XCTAssertNil(WindowPrefs.loadOrigin(for: size))
    }

    func testEdgeSittingPreferencePersistence() {
        let snap = snapshotDefaults()
        defer { restoreDefaults(snap) }
        XCTAssertFalse(WindowPrefs.loadEdgeSitting())
        WindowPrefs.saveEdgeSitting(true)
        XCTAssertTrue(WindowPrefs.loadEdgeSitting())
        WindowPrefs.saveSeatEdge(.top)
        XCTAssertEqual(WindowPrefs.loadSeatEdge(), .top)
        WindowPrefs.saveSeatEdge(.bottom)
        XCTAssertEqual(WindowPrefs.loadSeatEdge(), .bottom)
        WindowPrefs.saveSeatEdge(nil)
        XCTAssertNil(WindowPrefs.loadSeatEdge())
        WindowPrefs.saveEdgeSitting(false)
        XCTAssertFalse(WindowPrefs.loadEdgeSitting())
    }
}
