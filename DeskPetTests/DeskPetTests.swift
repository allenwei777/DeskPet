import XCTest
import AppKit
import ImageIO
import UniformTypeIdentifiers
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

final class EdgeCrawlTests: XCTestCase {
    private let visible = NSRect(x: 0, y: 64, width: 1440, height: 800)
    private let windowSize = NSSize(width: 200, height: 200)

    func testAdvanceAroundPerimeterStepsClockwise() {
        // Visual clockwise: bottom moves left, left moves up, top moves right, right moves down.
        let bottom = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: 300, y: 64), edge: .bottom,
                                                        distance: 20, size: windowSize, visibleFrame: visible)
        XCTAssertEqual(bottom.origin, NSPoint(x: 280, y: 64))
        XCTAssertEqual(bottom.edge, .bottom)

        let left = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: 0, y: 400), edge: .left,
                                                      distance: 20, size: windowSize, visibleFrame: visible)
        XCTAssertEqual(left.origin, NSPoint(x: 0, y: 420))
        XCTAssertEqual(left.edge, .left)

        let top = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: 700, y: 664), edge: .top,
                                                     distance: 20, size: windowSize, visibleFrame: visible)
        XCTAssertEqual(top.origin, NSPoint(x: 720, y: 664))
        XCTAssertEqual(top.edge, .top)

        let right = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: 1240, y: 300), edge: .right,
                                                       distance: 20, size: windowSize, visibleFrame: visible)
        XCTAssertEqual(right.origin, NSPoint(x: 1240, y: 280))
        XCTAssertEqual(right.edge, .right)
    }

    func testAdvanceAroundPerimeterTurnsAtEachCornerClockwise() {
        let maxX = visible.maxX - windowSize.width
        let maxY = visible.maxY - windowSize.height

        let bottomToLeft = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: visible.minX, y: visible.minY),
                                                              edge: .bottom, distance: 20,
                                                              size: windowSize, visibleFrame: visible)
        XCTAssertEqual(bottomToLeft.origin, NSPoint(x: visible.minX, y: visible.minY))
        XCTAssertEqual(bottomToLeft.edge, .left)

        let leftToTop = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: visible.minX, y: maxY),
                                                           edge: .left, distance: 20,
                                                           size: windowSize, visibleFrame: visible)
        XCTAssertEqual(leftToTop.origin, NSPoint(x: visible.minX, y: maxY))
        XCTAssertEqual(leftToTop.edge, .top)

        let topToRight = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: maxX, y: maxY),
                                                            edge: .top, distance: 20,
                                                            size: windowSize, visibleFrame: visible)
        XCTAssertEqual(topToRight.origin, NSPoint(x: maxX, y: maxY))
        XCTAssertEqual(topToRight.edge, .right)

        let rightToBottom = WindowPrefs.advanceAroundPerimeter(origin: NSPoint(x: maxX, y: visible.minY),
                                                               edge: .right, distance: 20,
                                                               size: windowSize, visibleFrame: visible)
        XCTAssertEqual(rightToBottom.origin, NSPoint(x: maxX, y: visible.minY))
        XCTAssertEqual(rightToBottom.edge, .bottom)
    }

    func testPerimeterLoopVisitsAllEdgesAndStaysOnEdge() {
        var origin = NSPoint(x: 100, y: visible.minY)
        var edge: SeatEdge = .bottom
        var seen: Set<String> = [edge.rawValue]
        for _ in 0..<220 {
            let next = WindowPrefs.advanceAroundPerimeter(origin: origin, edge: edge, distance: 20,
                                                          size: windowSize, visibleFrame: visible)
            origin = next.origin
            edge = next.edge
            seen.insert(edge.rawValue)
            let frame = NSRect(origin: origin, size: windowSize)
            XCTAssertEqual(origin, WindowPrefs.originFor(edge: edge, frame: frame, visibleFrame: visible))
            XCTAssertGreaterThanOrEqual(frame.minX, visible.minX)
            XCTAssertGreaterThanOrEqual(frame.minY, visible.minY)
            XCTAssertLessThanOrEqual(frame.maxX, visible.maxX)
            XCTAssertLessThanOrEqual(frame.maxY, visible.maxY)
        }
        XCTAssertEqual(seen, Set(["bottom", "right", "top", "left"]))
    }

    func testNearestEdgePositionFromMiddleAndSides() {
        // Center-ish but above the visible center: closest snapped position is the top edge
        let top = WindowPrefs.nearestEdgePosition(frame: NSRect(x: 600, y: 400, width: 200, height: 200),
                                                 visibleFrame: visible)
        XCTAssertEqual(top.edge, .top)
        XCTAssertEqual(top.origin, NSPoint(x: 600, y: 664))

        let right = WindowPrefs.nearestEdgePosition(frame: NSRect(x: 1200, y: 300, width: 200, height: 200),
                                                    visibleFrame: visible)
        XCTAssertEqual(right.edge, .right)
        XCTAssertEqual(right.origin, NSPoint(x: 1240, y: 300))

        let left = WindowPrefs.nearestEdgePosition(frame: NSRect(x: 10, y: 400, width: 200, height: 200),
                                                   visibleFrame: visible)
        XCTAssertEqual(left.edge, .left)
        XCTAssertEqual(left.origin, NSPoint(x: 0, y: 400))

        let bottom = WindowPrefs.nearestEdgePosition(frame: NSRect(x: 300, y: 80, width: 200, height: 200),
                                                     visibleFrame: visible)
        XCTAssertEqual(bottom.edge, .bottom)
        XCTAssertEqual(bottom.origin, NSPoint(x: 300, y: 64))
    }

    func testNearestEdgePositionOnSecondDisplay() {
        let second = NSRect(x: 2560, y: 128, width: 1728, height: 1085)
        let result = WindowPrefs.nearestEdgePosition(frame: NSRect(x: 4100, y: 500, width: 200, height: 200),
                                                    visibleFrame: second)
        XCTAssertEqual(result.edge, .right)
        XCTAssertEqual(result.origin, NSPoint(x: 4088, y: 500))
    }
}

final class WindowPrefsPersistenceTests: XCTestCase {
    private let keys = [
        "deskpet.window.scale",
        "deskpet.window.origin.x",
        "deskpet.window.origin.y",
        "deskpet.window.edgeSitting",
        "deskpet.window.edgeClimbing",
        "deskpet.window.seatEdge",
        "deskpet.window.crawlSpeedMultiplier",
        "deskpet.reminder.enabled",
        "deskpet.reminder.interval",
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

    func testEdgeClimbingPreferencePersistence() {
        let snap = snapshotDefaults()
        defer { restoreDefaults(snap) }
        UserDefaults.standard.removeObject(forKey: "deskpet.window.edgeClimbing")
        XCTAssertFalse(WindowPrefs.loadEdgeClimbing(), "edge crawling must be opt-in and off by default")
        WindowPrefs.saveEdgeClimbing(true)
        XCTAssertTrue(WindowPrefs.loadEdgeClimbing())
        WindowPrefs.saveEdgeClimbing(false)
        XCTAssertFalse(WindowPrefs.loadEdgeClimbing())
    }

    func testCrawlSpeedPreferenceDefaultsAndClamping() {
        let snap = snapshotDefaults()
        defer { restoreDefaults(snap) }
        UserDefaults.standard.removeObject(forKey: "deskpet.window.crawlSpeedMultiplier")
        XCTAssertEqual(WindowPrefs.loadCrawlSpeedMultiplier(), 1.0, accuracy: 0.0001,
                       "normal crawl speed must default to 1x")

        WindowPrefs.saveCrawlSpeedMultiplier(1.5)
        XCTAssertEqual(WindowPrefs.loadCrawlSpeedMultiplier(), 1.5, accuracy: 0.0001)

        WindowPrefs.saveCrawlSpeedMultiplier(0.1)
        XCTAssertEqual(WindowPrefs.loadCrawlSpeedMultiplier(), WindowPrefs.minCrawlSpeedMultiplier,
                       accuracy: 0.0001)

        WindowPrefs.saveCrawlSpeedMultiplier(9.0)
        XCTAssertEqual(WindowPrefs.loadCrawlSpeedMultiplier(), WindowPrefs.maxCrawlSpeedMultiplier,
                       accuracy: 0.0001)

        // Out-of-range values written externally fall back to the safe default on load.
        UserDefaults.standard.set(0.0, forKey: "deskpet.window.crawlSpeedMultiplier")
        XCTAssertEqual(WindowPrefs.loadCrawlSpeedMultiplier(), WindowPrefs.defaultCrawlSpeedMultiplier,
                       accuracy: 0.0001)

        XCTAssertEqual(WindowPrefs.crawlSpeedPresets.map(\.multiplier), [0.6, 1.0, 1.5, 2.0])
    }

    func testSittingReminderPreferencesDefaultOffAndClamping() {
        let snap = snapshotDefaults()
        defer { restoreDefaults(snap) }
        UserDefaults.standard.removeObject(forKey: "deskpet.reminder.enabled")
        UserDefaults.standard.removeObject(forKey: "deskpet.reminder.interval")
        XCTAssertFalse(WindowPrefs.loadSittingReminderEnabled(), "sitting reminder must be opt-in and off by default")
        XCTAssertEqual(WindowPrefs.loadSittingReminderInterval(), SittingReminderState.defaultInterval,
                       accuracy: 0.0001)

        WindowPrefs.saveSittingReminderEnabled(true)
        XCTAssertTrue(WindowPrefs.loadSittingReminderEnabled())
        WindowPrefs.saveSittingReminderEnabled(false)
        XCTAssertFalse(WindowPrefs.loadSittingReminderEnabled())

        WindowPrefs.saveSittingReminderInterval(45 * 60)
        XCTAssertEqual(WindowPrefs.loadSittingReminderInterval(), 45 * 60, accuracy: 0.0001)

        WindowPrefs.saveSittingReminderInterval(1)
        XCTAssertEqual(WindowPrefs.loadSittingReminderInterval(), SittingReminderState.minInterval,
                       accuracy: 0.0001)
        WindowPrefs.saveSittingReminderInterval(99_999)
        XCTAssertEqual(WindowPrefs.loadSittingReminderInterval(), SittingReminderState.maxInterval,
                       accuracy: 0.0001)

        // Out-of-range values written externally fall back to the safe default on load.
        UserDefaults.standard.set(0.0, forKey: "deskpet.reminder.interval")
        XCTAssertEqual(WindowPrefs.loadSittingReminderInterval(), SittingReminderState.defaultInterval,
                       accuracy: 0.0001)
    }
}


final class PomodoroTests: XCTestCase {
    func testInitialStateIsIdleAndInactive() {
        let state = PomodoroState()
        XCTAssertEqual(state.phase, .idle)
        XCTAssertFalse(state.isActive)
        XCTAssertFalse(state.isPaused)
        XCTAssertEqual(state.remaining, 0)
        XCTAssertEqual(state.formattedRemaining, "00:00")
    }

    func testStartRunsFocusCountdown() {
        var state = PomodoroState()
        state.start()
        XCTAssertEqual(state.phase, .focus)
        XCTAssertTrue(state.isActive)
        XCTAssertFalse(state.isPaused)
        XCTAssertEqual(state.remaining, 25 * 60)
        XCTAssertEqual(state.formattedRemaining, "25:00")

        XCTAssertEqual(state.advance(by: 60), [])
        XCTAssertEqual(state.remaining, 24 * 60)
        XCTAssertEqual(state.formattedRemaining, "24:00")
    }

    func testPauseFreezesCountdownUntilResumed() {
        var state = PomodoroState()
        state.start()
        state.advance(by: 100)
        state.pause()
        XCTAssertTrue(state.isPaused)

        XCTAssertEqual(state.advance(by: 500), [])
        XCTAssertEqual(state.remaining, 25 * 60 - 100)

        state.resume()
        XCTAssertFalse(state.isPaused)
        XCTAssertEqual(state.advance(by: 10), [])
        XCTAssertEqual(state.remaining, 25 * 60 - 110)
    }

    func testFocusEndTransitionsToFiveMinuteRest() {
        var state = PomodoroState()
        state.start()
        let events = state.advance(by: PomodoroState.focusDuration)
        XCTAssertEqual(events, [.focusFinished])
        XCTAssertEqual(state.phase, .rest)
        XCTAssertTrue(state.isActive)
        XCTAssertEqual(state.remaining, PomodoroState.restDuration)

        XCTAssertEqual(state.advance(by: 299), [])
        XCTAssertEqual(state.remaining, 1)
        let restEvents = state.advance(by: 1)
        XCTAssertEqual(restEvents, [.restFinished])
        XCTAssertEqual(state.phase, .idle)
        XCTAssertFalse(state.isActive)
        XCTAssertEqual(state.remaining, 0)
    }

    func testLargeAdvanceCanFinishFocusAndRestInOneStep() {
        var state = PomodoroState()
        state.start()
        let events = state.advance(by: PomodoroState.focusDuration + PomodoroState.restDuration + 30)
        XCTAssertEqual(events, [.focusFinished, .restFinished])
        XCTAssertEqual(state.phase, .idle)
        XCTAssertEqual(state.remaining, 0)
        XCTAssertFalse(state.isActive)
    }

    func testRestartFocusAndStop() {
        var state = PomodoroState()
        state.start()
        state.advance(by: 120)
        state.pause()
        state.restartFocus()
        XCTAssertEqual(state.phase, .focus)
        XCTAssertFalse(state.isPaused)
        XCTAssertEqual(state.remaining, PomodoroState.focusDuration)

        state.stop()
        XCTAssertEqual(state.phase, .idle)
        XCTAssertEqual(state.remaining, 0)
        XCTAssertFalse(state.isActive)
        XCTAssertFalse(state.isPaused)
    }

    func testIdleAndNonPositiveAdvanceAreIgnored() {
        var state = PomodoroState()
        XCTAssertEqual(state.advance(by: 100), [])
        state.start()
        XCTAssertEqual(state.advance(by: 0), [])
        XCTAssertEqual(state.advance(by: -5), [])
        XCTAssertEqual(state.remaining, PomodoroState.focusDuration)
    }

    func testSkipMovesFocusToRestThenIdle() {
        var state = PomodoroState()
        XCTAssertNil(state.skip())
        state.start()
        state.advance(by: 90)
        state.pause()

        XCTAssertEqual(state.skip(), .focusFinished)
        XCTAssertEqual(state.phase, .rest)
        XCTAssertEqual(state.remaining, PomodoroState.restDuration)
        XCTAssertFalse(state.isPaused)

        XCTAssertEqual(state.skip(), .restFinished)
        XCTAssertEqual(state.phase, .idle)
        XCTAssertFalse(state.isActive)
        XCTAssertNil(state.skip())
    }

    func testFormattingRoundsUpAndClampsAtZero() {
        XCTAssertEqual(PomodoroState.format(1500), "25:00")
        XCTAssertEqual(PomodoroState.format(1499), "24:59")
        XCTAssertEqual(PomodoroState.format(64.2), "01:05")
        XCTAssertEqual(PomodoroState.format(0.1), "00:01")
        XCTAssertEqual(PomodoroState.format(0), "00:00")
        XCTAssertEqual(PomodoroState.format(-10), "00:00")
    }
}


final class SittingReminderTests: XCTestCase {
    func testDefaultStateIsOffAndDoesNotAdvance() {
        var state = SittingReminderState()
        XCTAssertFalse(state.isEnabled)
        XCTAssertEqual(state.interval, 60 * 60)
        XCTAssertEqual(state.remaining, 60 * 60)
        XCTAssertFalse(state.advance(by: 5000))
        XCTAssertEqual(state.remaining, 60 * 60)
        XCTAssertEqual(state.formattedRemaining, "60:00")
        XCTAssertEqual(SittingReminderState.intervalPresets, [TimeInterval(30 * 60), TimeInterval(45 * 60), TimeInterval(60 * 60), TimeInterval(90 * 60)])
    }

    func testEnableAdvanceAndFireOncePerInterval() {
        var state = SittingReminderState()
        state.setEnabled(true)
        XCTAssertTrue(state.isEnabled)
        XCTAssertEqual(state.remaining, 60 * 60)

        XCTAssertFalse(state.advance(by: 60))
        XCTAssertEqual(state.remaining, 59 * 60)

        XCTAssertTrue(state.advance(by: 59 * 60))
        XCTAssertEqual(state.remaining, 60 * 60, "firing should restart a full interval")

        // A huge elapsed delta fires only once and does not leave a negative countdown.
        XCTAssertTrue(state.advance(by: 10 * 60 * 60))
        XCTAssertEqual(state.remaining, 60 * 60)
        XCTAssertTrue(state.advance(by: 60 * 60))

        state.setEnabled(false)
        XCTAssertFalse(state.advance(by: 5000))
        XCTAssertEqual(state.remaining, 60 * 60)
    }

    func testIntervalPresetsAndClamping() {
        var state = SittingReminderState()
        state.setEnabled(true)
        state.advance(by: 300)
        state.setInterval(45 * 60)
        XCTAssertEqual(state.interval, 45 * 60)
        XCTAssertEqual(state.remaining, 45 * 60, "changing interval resets the countdown")

        state.setInterval(1)
        XCTAssertEqual(state.interval, SittingReminderState.minInterval)
        XCTAssertEqual(state.remaining, SittingReminderState.minInterval)

        state.setInterval(99_999)
        XCTAssertEqual(state.interval, SittingReminderState.maxInterval)
        XCTAssertEqual(state.remaining, SittingReminderState.maxInterval)

        let clamped = SittingReminderState(isEnabled: true, interval: 10)
        XCTAssertEqual(clamped.interval, SittingReminderState.minInterval)
        XCTAssertEqual(clamped.remaining, SittingReminderState.minInterval)
    }

    func testSnoozeResetsToTenMinutesAndThenFires() {
        var state = SittingReminderState()
        state.setEnabled(true)
        state.advance(by: 20 * 60)
        state.snooze()
        XCTAssertEqual(state.remaining, SittingReminderState.snoozeDuration)
        XCTAssertEqual(state.formattedRemaining, "10:00")
        XCTAssertFalse(state.advance(by: 9 * 60))
        XCTAssertTrue(state.advance(by: 60))
        XCTAssertEqual(state.remaining, 60 * 60)

        state.snooze(900)
        XCTAssertEqual(state.remaining, 900)
        state.snooze(99_999)
        XCTAssertEqual(state.remaining, state.interval, "snooze cannot exceed the current interval")

        var shortState = SittingReminderState(isEnabled: true, interval: 5 * 60)
        shortState.snooze()
        XCTAssertEqual(shortState.remaining, 5 * 60)
    }

    func testResetRestartsFullInterval() {
        var state = SittingReminderState()
        state.setEnabled(true)
        state.advance(by: 1234)
        state.reset()
        XCTAssertEqual(state.remaining, 60 * 60)
    }

    func testDisabledOrNonPositiveAdvanceIsIgnored() {
        var state = SittingReminderState()
        state.setEnabled(true)
        state.advance(by: 30)
        XCTAssertFalse(state.advance(by: 0))
        XCTAssertFalse(state.advance(by: -20))
        XCTAssertEqual(state.remaining, 60 * 60 - 30)
    }
}

final class MoodStoreTests: XCTestCase {
    private final class TestClock {
        var now: Date
        init(_ date: Date) { self.now = date }
        func advance(_ seconds: TimeInterval) { now = now.addingTimeInterval(seconds) }
    }

    private func fixedDate(day: Int = 16, hour: Int = 12) -> Date {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 12
        comps.day = day
        comps.hour = hour
        return Calendar.current.date(from: comps)!
    }

    private func makeSuite() -> (UserDefaults, String) {
        let name = "DeskPetTests.MoodStore.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (defaults, name)
    }

    func testManualInteractionCooldownAndCap() {
        let clock = TestClock(fixedDate())
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        store.setWeeklyScheduleEnabled(false)
        store.set(50)

        XCTAssertTrue(store.interact())
        XCTAssertEqual(store.value, 56, accuracy: 0.0001)
        XCTAssertFalse(store.interact(), "immediate second click must be blocked by the 0.35s cooldown")
        XCTAssertEqual(store.value, 56, accuracy: 0.0001)

        clock.advance(0.34)
        XCTAssertFalse(store.interact())
        clock.advance(0.01)
        XCTAssertTrue(store.interact(), "click at exactly 0.35s is allowed")
        XCTAssertEqual(store.value, 62, accuracy: 0.0001)

        store.set(98)
        clock.advance(1)
        XCTAssertTrue(store.interact())
        XCTAssertEqual(store.value, 100, accuracy: 0.0001)
        clock.advance(1)
        XCTAssertTrue(store.interact())
        XCTAssertEqual(store.value, 100, accuracy: 0.0001, "interaction cannot exceed 100")
    }

    func testInteractionResetsDecayClock() {
        let clock = TestClock(fixedDate())
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        store.setWeeklyScheduleEnabled(false)
        store.set(50)

        clock.advance(100)
        store.tickDecay()
        XCTAssertEqual(store.value, 50, accuracy: 0.0001)
        XCTAssertTrue(store.interact())
        XCTAssertEqual(store.value, 56, accuracy: 0.0001)

        clock.advance(119)
        store.tickDecay()
        XCTAssertEqual(store.value, 56, accuracy: 0.0001, "interaction restarts the 2-minute decay window")
        clock.advance(1)
        store.tickDecay()
        XCTAssertEqual(store.value, 55, accuracy: 0.0001)
    }

    func testManualDecayEveryTwoMinutesPreservesRemainder() {
        let clock = TestClock(fixedDate())
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        store.setWeeklyScheduleEnabled(false)
        store.set(50)

        clock.advance(119)
        store.tickDecay()
        XCTAssertEqual(store.value, 50, accuracy: 0.0001)
        clock.advance(1)
        store.tickDecay()
        XCTAssertEqual(store.value, 49, accuracy: 0.0001)

        clock.advance(125)
        store.tickDecay()
        XCTAssertEqual(store.value, 48, accuracy: 0.0001)
        clock.advance(115)
        store.tickDecay()
        XCTAssertEqual(store.value, 47, accuracy: 0.0001, "remainder seconds carry over to the next decay step")
    }

    func testDecayClampsAtZeroAndNotifiesOnMoodChange() {
        let clock = TestClock(fixedDate())
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        store.setWeeklyScheduleEnabled(false)
        store.set(50)
        var changes: [(Mood, Mood)] = []
        store.onMoodChange = { changes.append(($0, $1)) }

        // 11 decay steps take 50 -> 39 (40 is still Calm), crossing Calm -> Sad exactly once.
        clock.advance(120 * 11)
        store.tickDecay()
        XCTAssertEqual(store.value, 39, accuracy: 0.0001)
        XCTAssertEqual(store.mood, .sad)
        XCTAssertEqual(changes.count, 1)
        XCTAssertEqual(changes.first?.0, .calm)
        XCTAssertEqual(changes.first?.1, .sad)

        store.set(3)
        clock.advance(120 * 10)
        store.tickDecay()
        XCTAssertEqual(store.value, 0, accuracy: 0.0001, "decay never goes below 0")
        XCTAssertEqual(store.mood, .verySad)
        clock.advance(120 * 5)
        store.tickDecay()
        XCTAssertEqual(store.value, 0, accuracy: 0.0001)
    }

    func testAutoModePausesDecayAndSwitchesAtDayBoundary() {
        let clock = TestClock(fixedDate(day: 16, hour: 12)) // Wednesday -> Calm
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        XCTAssertTrue(store.weeklyScheduleEnabled)
        XCTAssertEqual(store.mood, .calm)
        XCTAssertEqual(store.value, 50, accuracy: 0.0001)

        var changes: [(Mood, Mood)] = []
        store.onMoodChange = { changes.append(($0, $1)) }

        clock.advance(10 * 60)
        store.tickDecay()
        XCTAssertEqual(store.value, 50, accuracy: 0.0001, "decay is paused in auto mode")
        XCTAssertTrue(changes.isEmpty)

        clock.advance(24 * 60 * 60) // Thursday -> Happy
        store.tickDecay()
        XCTAssertEqual(store.mood, .happy)
        XCTAssertEqual(store.value, 70, accuracy: 0.0001)
        XCTAssertEqual(changes.count, 1)
        XCTAssertEqual(changes.first?.0, .calm)
        XCTAssertEqual(changes.first?.1, .happy)

        // Switching back to manual resets the decay clock; time spent in auto mode is not deducted.
        store.setWeeklyScheduleEnabled(false)
        store.tickDecay()
        XCTAssertEqual(store.value, 70, accuracy: 0.0001)
        clock.advance(120)
        store.tickDecay()
        XCTAssertEqual(store.value, 69, accuracy: 0.0001)
    }

    func testAutoModeInteractionStillReturnsTrueButDoesNotChangeValue() {
        let clock = TestClock(fixedDate())
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        XCTAssertTrue(store.weeklyScheduleEnabled)
        XCTAssertEqual(store.value, 50, accuracy: 0.0001)

        XCTAssertTrue(store.interact(), "auto mode clicks still drive hop/bubble feedback")
        XCTAssertEqual(store.value, 50, accuracy: 0.0001)
        clock.advance(0.1)
        XCTAssertFalse(store.interact(), "cooldown still applies in auto mode")
        XCTAssertEqual(store.value, 50, accuracy: 0.0001)
    }

    func testMoodPersistsAcrossReinitWithInjectedClock() {
        let clock = TestClock(fixedDate())
        let (defaults, suite) = makeSuite()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MoodStore(defaults: defaults, now: { clock.now })
        store.setWeeklyScheduleEnabled(false)
        store.set(50)
        clock.advance(120)
        store.tickDecay()
        XCTAssertEqual(store.value, 49, accuracy: 0.0001)

        let reloaded = MoodStore(defaults: defaults, now: { clock.now })
        XCTAssertFalse(reloaded.weeklyScheduleEnabled)
        XCTAssertEqual(reloaded.value, 49, accuracy: 0.0001)
        XCTAssertEqual(reloaded.mood, .calm)

        clock.advance(120)
        reloaded.tickDecay()
        XCTAssertEqual(reloaded.value, 48, accuracy: 0.0001)
    }
}

final class LocalizationTests: XCTestCase {
    private func makeDefaults() -> (UserDefaults, String) {
        let name = "DeskPetTests.Language.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (defaults, name)
    }

    func testSystemLanguageResolution() {
        XCTAssertEqual(LanguageStore.resolve(["zh-Hans-CN"]), .simplifiedChinese)
        XCTAssertEqual(LanguageStore.resolve(["zh-TW"]), .simplifiedChinese)
        XCTAssertEqual(LanguageStore.resolve(["zh"]), .simplifiedChinese)
        XCTAssertEqual(LanguageStore.resolve(["en-US"]), .english)
        XCTAssertEqual(LanguageStore.resolve(["ja-JP"]), .english)
        XCTAssertEqual(LanguageStore.resolve([]), .english)
        XCTAssertEqual(LanguageStore.resolve([""]), .english)
    }

    func testSystemSettingFollowsPreferredLanguages() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let zhStore = LanguageStore(defaults: defaults, preferredLanguages: { ["zh-Hans-CN"] })
        XCTAssertEqual(zhStore.setting, .system)
        XCTAssertEqual(zhStore.resolved, .simplifiedChinese)

        let enStore = LanguageStore(defaults: defaults, preferredLanguages: { ["en-GB"] })
        XCTAssertEqual(enStore.setting, .system)
        XCTAssertEqual(enStore.resolved, .english)
    }

    func testExplicitLanguageOverridesSystemAndPersists() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = LanguageStore(defaults: defaults, preferredLanguages: { ["zh-Hans-CN"] })
        XCTAssertEqual(store.resolved, .simplifiedChinese)

        store.set(.english)
        XCTAssertEqual(store.setting, .english)
        XCTAssertEqual(store.resolved, .english)
        XCTAssertEqual(defaults.string(forKey: AppLanguage.defaultsKey), "en")

        let reloaded = LanguageStore(defaults: defaults, preferredLanguages: { ["zh-Hans-CN"] })
        XCTAssertEqual(reloaded.setting, .english)
        XCTAssertEqual(reloaded.resolved, .english)

        reloaded.set(.simplifiedChinese)
        XCTAssertEqual(reloaded.resolved, .simplifiedChinese)
        let reloadedAgain = LanguageStore(defaults: defaults, preferredLanguages: { ["en-US"] })
        XCTAssertEqual(reloadedAgain.resolved, .simplifiedChinese)

        reloadedAgain.set(.system)
        XCTAssertEqual(reloadedAgain.resolved, .english, "system setting should follow the injected locale again")
    }

    func testInvalidStoredLanguageFallsBackToSystem() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set("klingon", forKey: AppLanguage.defaultsKey)
        let store = LanguageStore(defaults: defaults, preferredLanguages: { ["en-US"] })
        XCTAssertEqual(store.setting, .system)
        XCTAssertEqual(store.resolved, .english)
    }

    func testChineseAndEnglishStringsSwitch() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)

        XCTAssertEqual(zh.moodTitle(.calm), "平和")
        XCTAssertEqual(en.moodTitle(.calm), "Calm")
        XCTAssertEqual(zh.settingsGazeFollow, "鼠标靠近时眼神跟随")
        XCTAssertEqual(en.settingsGazeFollow, "Eyes follow cursor nearby")
        XCTAssertFalse(zh.settingsGazeNote.isEmpty)
        XCTAssertFalse(en.settingsGazeNote.isEmpty)
        XCTAssertEqual(zh.quit, "退出")
        XCTAssertEqual(en.quit, "Quit")
        XCTAssertEqual(zh.edgeClimbing, "去散步")
        XCTAssertEqual(en.edgeClimbing, "Go for a walk")
        XCTAssertEqual(zh.edgeClimbingStop, "歇会")
        XCTAssertEqual(en.edgeClimbingStop, "Take a break")
        XCTAssertEqual(zh.edgeClimbStartedBubble, "去散步啦～")
        XCTAssertEqual(en.edgeClimbStartedBubble, "Out for a walk~")
        XCTAssertEqual(zh.edgeClimbStoppedBubble, "歇会儿～")
        XCTAssertEqual(en.edgeClimbStoppedBubble, "Taking a break~")
        XCTAssertEqual(zh.crawlSpeedPresetTitle(0.6), "慢（0.6×）")
        XCTAssertEqual(en.crawlSpeedPresetTitle(0.6), "Slow (0.6×)")
        XCTAssertEqual(zh.crawlSpeedPresetTitle(1.0), "标准（1×）")
        XCTAssertEqual(en.crawlSpeedPresetTitle(1.0), "Normal (1×)")
        XCTAssertEqual(zh.pomodoroMenuTitle(phase: .focus, isPaused: false, remaining: "24:59"),
                       "番茄钟：专注中 24:59")
        XCTAssertEqual(en.pomodoroMenuTitle(phase: .focus, isPaused: false, remaining: "24:59"),
                       "Pomodoro: Focus 24:59")
        XCTAssertEqual(en.pomodoroMenuTitle(phase: .rest, isPaused: true, remaining: "05:00"),
                       "Pomodoro: Paused 05:00")
        XCTAssertEqual(zh.sittingReminderMenuTitle(isEnabled: true, remaining: "59:59"),
                       "久坐提醒：59:59")
        XCTAssertEqual(en.sittingReminderMenuTitle(isEnabled: true, remaining: "59:59"),
                       "Sitting reminder: 59:59")
        XCTAssertEqual(en.sittingReminderPresetTitle(seconds: 3600, isDefault: true), "60 min (default)")
        XCTAssertEqual(zh.sittingReminderPresetTitle(seconds: 3600, isDefault: true), "60 分钟（默认）")
    }

    func testEveryMoodHasBubblesAndTitlesInBothLanguages() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        for mood in Mood.allCases {
            XCTAssertFalse(zh.moodTitle(mood).isEmpty)
            XCTAssertFalse(en.moodTitle(mood).isEmpty)
            XCTAssertFalse(zh.moodBubbles(mood).isEmpty)
            XCTAssertFalse(en.moodBubbles(mood).isEmpty)
            XCTAssertNotEqual(zh.moodTitle(mood), en.moodTitle(mood))
        }
    }

    func testEnglishMenuStringsAvoidChineseCharacters() {
        let en = Strings(language: .english)
        let values = [
            en.weeklySchedule, en.edgeSitting, en.edgeClimbing, en.edgeClimbingStop,
            en.edgeClimbStartedBubble, en.edgeClimbStoppedBubble, en.crawlSpeed,
            en.patHead, en.setMoodTest, en.appearance, en.size,
            en.resetPosition, en.quit, en.focusFinishedBubble, en.restFinishedBubble,
            en.pomodoroPausedBubble, en.pomodoroStoppedBubble, en.sittingReminderEnable,
            en.sittingReminderInterval, en.sittingReminderReset, en.sittingReminderTest,
            en.sittingReminderDueBubble, en.sittingReminderDisabledBubble,
            en.napMenu, en.napEnable, en.napDelay,
            en.napDelayPresetTitle(seconds: 600, isDefault: true),
            en.napEnabledBubble(minutes: 10), en.napDisabledBubble,
            en.napDelayBubble(minutes: 15), en.napStartBubble, en.napWakeBubble,
            en.moodMenuTitle(mood: .superHappy, value: 90, auto: true),
            en.pomodoroToggleTitle(isPaused: false, remaining: "24:59"),
            en.pomodoroSkipTitle(phase: .focus),
            en.pomodoroStartTitle(focusMinutes: 25),
            en.pomodoroRestartTitle(focusMinutes: 25),
        ]
        for value in values {
            XCTAssertFalse(value.containsChineseCharacters, "English string contains Chinese: \(value)")
        }
        for mood in Mood.allCases {
            for bubble in en.moodBubbles(mood) {
                XCTAssertFalse(bubble.containsChineseCharacters, "English bubble contains Chinese: \(bubble)")
            }
        }
    }
}

private extension String {
    var containsChineseCharacters: Bool {
        unicodeScalars.contains { scalar in
            (0x4E00...0x9FFF).contains(scalar.value)
        }
    }
}

final class CoatThemeTests: XCTestCase {
    private func makeDefaults() -> (UserDefaults, String) {
        let name = "DeskPetTests.Coat.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (defaults, name)
    }

    func testFiveCoatsWithCreamDefault() {
        XCTAssertEqual(CoatTheme.allCases.count, 5)
        XCTAssertEqual(CoatTheme.defaultCoat, .cream)
        XCTAssertEqual(CoatTheme.allCases.first, .cream)
    }

    func testCoatPreferenceDefaultsAndPersists() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertEqual(AppearancePrefs.loadCoat(from: defaults), .cream)
        for coat in CoatTheme.allCases {
            AppearancePrefs.saveCoat(coat, to: defaults)
            XCTAssertEqual(AppearancePrefs.loadCoat(from: defaults), coat)
            XCTAssertEqual(defaults.string(forKey: AppearancePrefs.coatKey), coat.rawValue)
        }
    }

    func testInvalidStoredCoatFallsBackToCream() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set("dragon", forKey: AppearancePrefs.coatKey)
        XCTAssertEqual(AppearancePrefs.loadCoat(from: defaults), .cream)
        defaults.set("", forKey: AppearancePrefs.coatKey)
        XCTAssertEqual(AppearancePrefs.loadCoat(from: defaults), .cream)
    }

    func testPaletteProvidesAllRequiredColorsAndOnlyTuxedoHasPatches() {
        for coat in CoatTheme.allCases {
            let palette = coat.palette
            XCTAssertNotNil(palette.outline)
            XCTAssertNotNil(palette.fur)
            XCTAssertNotNil(palette.earInner)
            XCTAssertNotNil(palette.ink)
            XCTAssertNotNil(palette.belly)
            XCTAssertNotNil(palette.blush)
            XCTAssertNotNil(palette.nose)
            XCTAssertNotNil(palette.tail)
            XCTAssertNotNil(palette.tear)
            XCTAssertNotNil(palette.heart)
            if coat == .tuxedo {
                XCTAssertNotNil(palette.patch)
            } else {
                XCTAssertNil(palette.patch, "\(coat) should not draw tuxedo patches")
            }
        }
    }

    func testCoatNamesAndBubbleAreLocalized() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        XCTAssertEqual(zh.coatName(.cream), "奶油")
        XCTAssertEqual(en.coatName(.cream), "Cream")
        XCTAssertEqual(zh.coatName(.tuxedo), "奶牛猫")
        XCTAssertEqual(en.coatName(.tuxedo), "Tuxedo")
        XCTAssertEqual(zh.coatChangedBubble(.orange), "毛色：橘猫")
        XCTAssertEqual(en.coatChangedBubble(.orange), "Coat: Orange")
        for coat in CoatTheme.allCases {
            XCTAssertFalse(en.coatName(coat).containsChineseCharacters)
            XCTAssertFalse(en.coatChangedBubble(coat).containsChineseCharacters)
        }
    }
}

final class NapStateTests: XCTestCase {
    private func makeDefaults() -> (UserDefaults, String) {
        let name = "DeskPetTests.Nap.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (defaults, name)
    }

    func testDefaultsOffWithTenMinuteDelay() {
        var state = NapState()
        XCTAssertFalse(state.isEnabled)
        XCTAssertFalse(state.isResting)
        XCTAssertEqual(state.threshold, 10 * 60)
        XCTAssertEqual(state.idleElapsed, 0)
        XCTAssertEqual(NapState.thresholdPresets, [TimeInterval(5 * 60), TimeInterval(10 * 60), TimeInterval(15 * 60), TimeInterval(30 * 60)])
        XCTAssertTrue(NapState.thresholdPresets.contains(NapState.defaultThreshold))
        state.advance(by: 3600) // value type: copy, no trigger
        XCTAssertFalse(state.isResting)
    }

    func testDisabledNapNeverTriggersEvenAfterVeryLongIdle() {
        var state = NapState(isEnabled: false, threshold: 5 * 60)
        XCTAssertFalse(state.advance(by: 99999))
        XCTAssertFalse(state.isResting)
    }

    func testEnableAndAdvanceTriggersOnceAtThreshold() {
        var state = NapState(isEnabled: true, threshold: 10 * 60)
        XCTAssertFalse(state.advance(by: 599))
        XCTAssertEqual(state.idleElapsed, 599)
        XCTAssertFalse(state.isResting)

        XCTAssertTrue(state.advance(by: 1))
        XCTAssertTrue(state.isResting)
        XCTAssertEqual(state.idleElapsed, 600)

        // 已经打盹后继续推进只返回一次 true
        XCTAssertFalse(state.advance(by: 600))
        XCTAssertFalse(state.advance(by: 600))
        XCTAssertEqual(state.idleElapsed, 600)
    }

    func testLargeElapsedDeltaIsSingleTransition() {
        var state = NapState(isEnabled: true, threshold: 60)
        XCTAssertTrue(state.advance(by: 24 * 60 * 60))
        XCTAssertTrue(state.isResting)
        XCTAssertEqual(state.idleElapsed, 60)
        XCTAssertFalse(state.advance(by: 60))
    }

    func testInteractionWakesAndResetsIdleTimer() {
        var state = NapState(isEnabled: true, threshold: 60)
        XCTAssertFalse(state.noteInteraction()) // not resting yet
        XCTAssertTrue(state.advance(by: 60))
        XCTAssertTrue(state.isResting)
        XCTAssertTrue(state.noteInteraction())
        XCTAssertFalse(state.isResting)
        XCTAssertEqual(state.idleElapsed, 0)
        XCTAssertFalse(state.noteInteraction()) // second interaction is not a wake-up
        XCTAssertFalse(state.advance(by: 59))
        XCTAssertTrue(state.advance(by: 1))
    }

    func testSetEnabledAndThresholdResetRestingState() {
        var state = NapState(isEnabled: true, threshold: 60)
        XCTAssertTrue(state.advance(by: 60))
        state.setEnabled(false)
        XCTAssertFalse(state.isEnabled)
        XCTAssertFalse(state.isResting)
        XCTAssertEqual(state.idleElapsed, 0)
        XCTAssertFalse(state.advance(by: 100))

        state.setEnabled(true)
        XCTAssertFalse(state.isResting)
        XCTAssertFalse(state.advance(by: 59))
        state.setThreshold(5 * 60)
        XCTAssertFalse(state.isResting)
        XCTAssertEqual(state.idleElapsed, 0)
        XCTAssertEqual(state.threshold, 5 * 60)
        XCTAssertFalse(state.advance(by: 299))
        XCTAssertTrue(state.advance(by: 1))
    }

    func testClampThresholdAndMinimums() {
        XCTAssertEqual(NapState.clampThreshold(-100), NapState.minThreshold)
        XCTAssertEqual(NapState.clampThreshold(0), NapState.minThreshold)
        XCTAssertEqual(NapState.clampThreshold(10 * 60), 10 * 60)
        XCTAssertEqual(NapState.clampThreshold(999999), NapState.maxThreshold)
        var state = NapState(isEnabled: true, threshold: -5)
        XCTAssertEqual(state.threshold, 60)
        XCTAssertFalse(state.advance(by: 59))
        XCTAssertTrue(state.advance(by: 1))
    }

    func testPrefsDefaultsOffAndTenMinutes() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertFalse(NapPrefs.loadEnabled(from: defaults))
        XCTAssertEqual(NapPrefs.loadThreshold(from: defaults), 10 * 60)
        XCTAssertEqual(NapPrefs.enabledKey, "deskpet.nap.enabled")
        XCTAssertEqual(NapPrefs.thresholdKey, "deskpet.nap.idleSeconds")
    }

    func testPrefsPersistAndClampInvalidValues() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }

        NapPrefs.saveEnabled(true, to: defaults)
        NapPrefs.saveThreshold(15 * 60, to: defaults)
        XCTAssertTrue(NapPrefs.loadEnabled(from: defaults))
        XCTAssertEqual(NapPrefs.loadThreshold(from: defaults), 15 * 60)

        NapPrefs.saveEnabled(false, to: defaults)
        XCTAssertFalse(NapPrefs.loadEnabled(from: defaults))

        defaults.set(0.0, forKey: NapPrefs.thresholdKey)
        XCTAssertEqual(NapPrefs.loadThreshold(from: defaults), NapState.defaultThreshold)
        defaults.set(-600.0, forKey: NapPrefs.thresholdKey)
        XCTAssertEqual(NapPrefs.loadThreshold(from: defaults), NapState.defaultThreshold)
        defaults.set(999999.0, forKey: NapPrefs.thresholdKey)
        XCTAssertEqual(NapPrefs.loadThreshold(from: defaults), NapState.defaultThreshold)

        NapPrefs.saveThreshold(999999, to: defaults)
        XCTAssertEqual(NapPrefs.loadThreshold(from: defaults), NapState.maxThreshold)
    }

    func testNapStringsBothLanguages() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        XCTAssertEqual(zh.napMenu, "空闲打盹")
        XCTAssertEqual(en.napMenu, "Doze when idle")
        XCTAssertEqual(zh.napDelayPresetTitle(seconds: 600, isDefault: true), "10 分钟（默认）")
        XCTAssertEqual(en.napDelayPresetTitle(seconds: 600, isDefault: true), "10 min (default)")
        XCTAssertEqual(en.napDelayPresetTitle(seconds: 5 * 60, isDefault: false), "5 min")
        XCTAssertEqual(en.napEnabledBubble(minutes: 10), "Doze on: after 10 min idle~")
        XCTAssertEqual(en.napDisabledBubble, "Doze off")
        XCTAssertEqual(en.napDelayBubble(minutes: 15), "Idle delay: 15 min")
        XCTAssertEqual(en.napStartBubble, "Zzz... dozing off~")
        XCTAssertEqual(en.napWakeBubble, "Yawn... I'm awake~")
        for value in [zh.napMenu, zh.napEnable, zh.napDelay, zh.napStartBubble, zh.napWakeBubble,
                      en.napMenu, en.napEnable, en.napDelay, en.napStartBubble, en.napWakeBubble] {
            XCTAssertFalse(value.isEmpty)
        }
    }
}

final class SettleBounceTests: XCTestCase {
    func testDurationAndBoundedResponses() {
        XCTAssertGreaterThan(SettleBounce.duration, 0.1)
        XCTAssertLessThan(SettleBounce.duration, 0.5)
        XCTAssertEqual(SettleBounce.scales(progress: 1).x, 1, accuracy: 0.0001)
        XCTAssertEqual(SettleBounce.scales(progress: 1).y, 1, accuracy: 0.0001)
        XCTAssertEqual(SettleBounce.scales(progress: 2).x, 1, accuracy: 0.0001)
        XCTAssertEqual(SettleBounce.scales(progress: 2).y, 1, accuracy: 0.0001)
    }

    func testStartsWithSquashThenReboundsAndSettles() {
        let start = SettleBounce.scales(progress: 0)
        XCTAssertGreaterThan(start.x, 1)
        XCTAssertLessThan(start.y, 1)
        XCTAssertEqual(start.x, 1 + SettleBounce.squashX, accuracy: 0.0001)
        XCTAssertEqual(start.y, 1 - SettleBounce.squashY, accuracy: 0.0001)

        // 阻尼余弦在半程跨过零位，产生一次很小的反向回弹，而不是停在 1
        let middle = SettleBounce.scales(progress: 0.5)
        XCTAssertLessThan(middle.x, 1)
        XCTAssertGreaterThan(middle.y, 1)
        XCTAssertEqual(middle.x, 1, accuracy: 0.01)
        XCTAssertEqual(middle.y, 1, accuracy: 0.01)

        // 采样过程中缩放始终为正且有界，不会突然放大/缩小到极端值
        for i in 0...20 {
            let s = SettleBounce.scales(progress: CGFloat(i) / 20)
            XCTAssertGreaterThan(s.x, 0.85)
            XCTAssertLessThan(s.x, 1.15)
            XCTAssertGreaterThan(s.y, 0.85)
            XCTAssertLessThan(s.y, 1.15)
        }
    }

    func testNegativeProgressIsClampedToStart() {
        let negative = SettleBounce.scales(progress: -1)
        let start = SettleBounce.scales(progress: 0)
        XCTAssertEqual(negative.x, start.x, accuracy: 0.0001)
        XCTAssertEqual(negative.y, start.y, accuracy: 0.0001)
    }
}

final class AnimationCadenceTests: XCTestCase {
    func testActiveAndIdleIntervals() {
        XCTAssertGreaterThan(AnimationCadence.idleInterval, AnimationCadence.activeInterval)
        XCTAssertEqual(AnimationCadence.interval(needsSmoothAnimation: true), 1.0 / 30.0, accuracy: 0.0001)
        XCTAssertEqual(AnimationCadence.interval(needsSmoothAnimation: false), 1.0 / 10.0, accuracy: 0.0001)
    }

    func testIdleRateSavesPowerWithoutZeroingTime() {
        // 10fps 下 dt 仍然是正的，每秒累计 10 帧用于 mood/落盘计数
        let dt = CGFloat(AnimationCadence.idleInterval)
        XCTAssertGreaterThan(dt, 0)
        XCTAssertEqual(dt * 10, 1.0, accuracy: 0.0001)
    }
}

final class MotionPolicyTests: XCTestCase {
    func testBreathingStopsUnderReduceMotion() {
        for time in [CGFloat(0), 0.4, 1.2, 3.1] {
            XCTAssertEqual(MotionPolicy.breathingScale(reduceMotion: true, time: time, speed: 1.7, amplitude: 0.013), 1)
            XCTAssertEqual(MotionPolicy.breathingScale(reduceMotion: false, time: 0, speed: 1.7, amplitude: 0.013), 1, accuracy: 0.0001)
        }
        let peak = MotionPolicy.breathingScale(reduceMotion: false, time: .pi / 2, speed: 1, amplitude: 0.1)
        XCTAssertEqual(peak, 1.1, accuracy: 0.0001)
        let trough = MotionPolicy.breathingScale(reduceMotion: false, time: 3 * .pi / 2, speed: 1, amplitude: 0.1)
        XCTAssertEqual(trough, 0.9, accuracy: 0.0001)
    }

    func testCrawlCreepDisabledUnderReduceMotion() {
        for phase in [CGFloat(0), .pi / 2, .pi, 3 * .pi / 2] {
            let creep = MotionPolicy.crawlCreep(reduceMotion: true, phase: phase)
            XCTAssertEqual(creep.x, 1)
            XCTAssertEqual(creep.y, 1)
        }
    }

    func testCrawlCreepStretchAndSquash() {
        let stretch = MotionPolicy.crawlCreep(reduceMotion: false, phase: .pi / 2)
        XCTAssertEqual(stretch.x, 1 + MotionPolicy.crawlCreepStretch, accuracy: 0.0001)
        XCTAssertEqual(stretch.y, 1 - MotionPolicy.crawlCreepSquash, accuracy: 0.0001)
        let squash = MotionPolicy.crawlCreep(reduceMotion: false, phase: 3 * .pi / 2)
        XCTAssertEqual(squash.x, 1 - MotionPolicy.crawlCreepStretch, accuracy: 0.0001)
        XCTAssertEqual(squash.y, 1 + MotionPolicy.crawlCreepSquash, accuracy: 0.0001)
    }

    func testDecorativeHopAndSettleDisabledUnderReduceMotion() {
        XCTAssertNil(MotionPolicy.hopVelocity(reduceMotion: true, base: 4.6))
        XCTAssertEqual(MotionPolicy.hopVelocity(reduceMotion: false, base: 4.6), 4.6)
        XCTAssertFalse(MotionPolicy.shouldPlaySettleBounce(reduceMotion: true))
        XCTAssertTrue(MotionPolicy.shouldPlaySettleBounce(reduceMotion: false))
    }

    func testCornerTurnCompletesImmediatelyUnderReduceMotion() {
        XCTAssertFalse(MotionPolicy.shouldAnimateCornerTurn(reduceMotion: true))
        XCTAssertTrue(MotionPolicy.shouldAnimateCornerTurn(reduceMotion: false))
        XCTAssertEqual(MotionPolicy.cornerTurnProgress(reduceMotion: true, elapsed: 0, duration: 0.24), 1)
        XCTAssertEqual(MotionPolicy.cornerTurnProgress(reduceMotion: true, elapsed: 0.01, duration: 0.24), 1)
    }

    func testCornerTurnProgressClampedAndEased() {
        XCTAssertEqual(MotionPolicy.cornerTurnProgress(reduceMotion: false, elapsed: -0.1, duration: 0.24), 0)
        XCTAssertEqual(MotionPolicy.cornerTurnProgress(reduceMotion: false, elapsed: 0.12, duration: 0.24), 0.5, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.cornerTurnProgress(reduceMotion: false, elapsed: 0.5, duration: 0.24), 1)
        XCTAssertEqual(MotionPolicy.cornerTurnProgress(reduceMotion: false, elapsed: 0.1, duration: 0), 1)
        XCTAssertEqual(MotionPolicy.easedProgress(-1), 0)
        XCTAssertEqual(MotionPolicy.easedProgress(0.5), 0.5, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.easedProgress(0.25), 0.15625, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.easedProgress(0.75), 0.84375, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.easedProgress(2), 1)
    }

    func testFloatOffsetDisabledUnderReduceMotion() {
        XCTAssertEqual(MotionPolicy.floatOffset(reduceMotion: true, time: 1.3, speed: 3, amplitude: 5), 0)
        XCTAssertEqual(MotionPolicy.floatOffset(reduceMotion: true, time: 2.7, speed: 2.2, amplitude: 2.5, phase: .pi / 2), 0)
        let rising = MotionPolicy.floatOffset(reduceMotion: false, time: 1, speed: 1, amplitude: 5)
        XCTAssertEqual(rising, sin(1.0) * 5, accuracy: 0.0001)
        let peak = MotionPolicy.floatOffset(reduceMotion: false, time: 0, speed: 1, amplitude: 5, phase: .pi / 2)
        XCTAssertEqual(peak, 5, accuracy: 0.0001)
    }
}

final class AccessibilityStringsTests: XCTestCase {
    func testAccessibilityStringsBothLanguages() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        XCTAssertEqual(zh.petAccessibilityLabel, "DeskPet 桌面宠物")
        XCTAssertEqual(en.petAccessibilityLabel, "DeskPet desktop pet")
        XCTAssertEqual(zh.petAccessibilityRoleDescription, "桌面宠物")
        XCTAssertEqual(en.petAccessibilityRoleDescription, "Desktop pet")
        XCTAssertEqual(en.petAccessibilityValue(mood: .happy, coat: .cream, isResting: false),
                       "Coat: Cream, Mood: Happy")
        XCTAssertEqual(en.petAccessibilityValue(mood: .verySad, coat: .tuxedo, isResting: true),
                       "Coat: Tuxedo, Mood: Dozing")
        XCTAssertEqual(zh.petAccessibilityValue(mood: .superHappy, coat: .black, isResting: false),
                       "毛色：黑猫，心情：超级快乐")
        XCTAssertEqual(zh.petAccessibilityValue(mood: .verySad, coat: .tuxedo, isResting: true),
                       "毛色：奶牛猫，心情：正在打盹")
        XCTAssertTrue(en.petAccessibilityHelp.contains("right-click"))
        XCTAssertTrue(zh.petAccessibilityHelp.contains("右键"))
    }
}

final class ScreenRecoveryGeometryTests: XCTestCase {
    func testClampedOriginKeepsWindowInsideVisibleFrame() {
        let visible = NSRect(x: 0, y: 64, width: 1440, height: 800)
        let size = NSSize(width: 200, height: 200)
        XCTAssertEqual(WindowPrefs.clampedOrigin(origin: NSPoint(x: -500, y: -300), size: size, visibleFrame: visible),
                       NSPoint(x: 0, y: 64))
        XCTAssertEqual(WindowPrefs.clampedOrigin(origin: NSPoint(x: 2000, y: 2000), size: size, visibleFrame: visible),
                       NSPoint(x: 1240, y: 664))
        XCTAssertEqual(WindowPrefs.clampedOrigin(origin: NSPoint(x: 300, y: 400), size: size, visibleFrame: visible),
                       NSPoint(x: 300, y: 400))
    }

    func testClampedOriginUsesSecondaryDisplayCoordinates() {
        let second = NSRect(x: 2560, y: 128, width: 1728, height: 1085)
        let size = NSSize(width: 200, height: 200)
        XCTAssertEqual(WindowPrefs.clampedOrigin(origin: NSPoint(x: 100, y: 50), size: size, visibleFrame: second),
                       NSPoint(x: 2560, y: 128))
        XCTAssertEqual(WindowPrefs.clampedOrigin(origin: NSPoint(x: 4600, y: 1500), size: size, visibleFrame: second),
                       NSPoint(x: 4088, y: 1013))
    }

    func testClampedOriginHandlesVisibleFrameSmallerThanWindow() {
        let tiny = NSRect(x: 10, y: 20, width: 120, height: 100)
        let size = NSSize(width: 200, height: 200)
        XCTAssertEqual(WindowPrefs.clampedOrigin(origin: NSPoint(x: 500, y: 500), size: size, visibleFrame: tiny),
                       NSPoint(x: 10, y: 20))
    }
}

final class CustomPetImageTests: XCTestCase {
    private func makeTemporaryDirectory() -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("deskpet-custom-image-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        return dir
    }

    private func makePNGData(color: NSColor, width: Int = 40, height: Int = 40) -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = NSSize(width: width, height: height)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
        color.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])!
    }

    private func makeItem(id: String, data: Data) -> CustomPetImageLibraryItem {
        CustomPetImageLibraryItem(id: id, data: data, image: NSImage(data: data)!)
    }

    private func writeTestPNG(width: Int, height: Int, to url: URL) {
        try! makePNGData(color: .systemOrange, width: width, height: height).write(to: url)
    }

    private func writeTransparentTestPNG(width: Int, height: Int, opaqueRect: CGRect, to url: URL) {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = NSSize(width: width, height: height)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
        let cg = NSGraphicsContext.current!.cgContext
        cg.clear(CGRect(x: 0, y: 0, width: width, height: height))
        NSColor.systemOrange.setFill()
        NSBezierPath(rect: opaqueRect).fill()
        NSGraphicsContext.restoreGraphicsState()
        try! rep.representation(using: .png, properties: [:])!.write(to: url)
    }

    func testFitWideImagePreservesAspectAndBottomAlignment() {
        let bounds = CGRect(x: 32, y: 26, width: 136, height: 136)
        let rect = CustomPetImageFit.rect(sourceSize: CGSize(width: 200, height: 100), in: bounds)
        XCTAssertEqual(rect.width, 136, accuracy: 0.001)
        XCTAssertEqual(rect.height, 68, accuracy: 0.001)
        XCTAssertEqual(rect.midX, bounds.midX, accuracy: 0.001)
        XCTAssertEqual(rect.minY, bounds.minY, accuracy: 0.001)
    }

    func testFitTallImagePreservesAspectAndBottomAlignment() {
        let bounds = CGRect(x: 32, y: 26, width: 136, height: 136)
        let rect = CustomPetImageFit.rect(sourceSize: CGSize(width: 100, height: 200), in: bounds)
        XCTAssertEqual(rect.width, 68, accuracy: 0.001)
        XCTAssertEqual(rect.height, 136, accuracy: 0.001)
        XCTAssertEqual(rect.midX, bounds.midX, accuracy: 0.001)
        XCTAssertEqual(rect.minY, bounds.minY, accuracy: 0.001)
    }

    func testFitSquareImageFillsBounds() {
        let bounds = CGRect(x: 32, y: 26, width: 136, height: 136)
        let rect = CustomPetImageFit.rect(sourceSize: CGSize(width: 512, height: 512), in: bounds)
        XCTAssertEqual(rect, bounds)
    }

    func testFitRejectsZeroOrNegativeSizes() {
        let bounds = CGRect(x: 0, y: 0, width: 136, height: 136)
        XCTAssertEqual(CustomPetImageFit.rect(sourceSize: .zero, in: bounds), .zero)
        XCTAssertEqual(CustomPetImageFit.rect(sourceSize: CGSize(width: -10, height: 20), in: bounds), .zero)
        XCTAssertEqual(CustomPetImageFit.rect(sourceSize: CGSize(width: 20, height: 20),
                                               in: CGRect(x: 0, y: 0, width: 0, height: 136)), .zero)
    }

    func testNormalizesAndDownscalesToPNG() {
        let dir = makeTemporaryDirectory()
        let source = dir.appendingPathComponent("source.png")
        writeTestPNG(width: 160, height: 80, to: source)

        let data = CustomPetImageStore.normalizedPNGData(from: source, maxPixelSize: 64)
        XCTAssertNotNil(data)
        let rep = NSBitmapImageRep(data: data!)
        XCTAssertEqual(rep?.pixelsWide, 64)
        XCTAssertEqual(rep?.pixelsHigh, 32)
        XCTAssertGreaterThan(data?.count ?? 0, 0)
    }

    func testNormalizesAndTrimsTransparentMargins() {
        let dir = makeTemporaryDirectory()
        let source = dir.appendingPathComponent("padded.png")
        writeTransparentTestPNG(width: 100, height: 100,
                                opaqueRect: CGRect(x: 35, y: 40, width: 30, height: 20),
                                to: source)
        let data = CustomPetImageStore.normalizedPNGData(from: source, maxPixelSize: 100)
        XCTAssertNotNil(data)
        let rep = NSBitmapImageRep(data: data!)
        XCTAssertEqual(rep?.pixelsWide, 30)
        XCTAssertEqual(rep?.pixelsHigh, 20)
    }

    func testNormalizesRejectsFullyTransparentImage() {
        let dir = makeTemporaryDirectory()
        let transparent = dir.appendingPathComponent("transparent.png")
        writeTransparentTestPNG(width: 32, height: 32, opaqueRect: .zero, to: transparent)
        XCTAssertNil(CustomPetImageStore.normalizedPNGData(from: transparent))
    }

    func testIsValidItemIDRejectsPathTraversalAndSeparators() {
        XCTAssertTrue(CustomPetImageStore.isValidItemID("img-123_abc"))
        XCTAssertTrue(CustomPetImageStore.isValidItemID("legacy-1"))
        XCTAssertFalse(CustomPetImageStore.isValidItemID(""))
        XCTAssertFalse(CustomPetImageStore.isValidItemID("../evil"))
        XCTAssertFalse(CustomPetImageStore.isValidItemID("a/b"))
        XCTAssertFalse(CustomPetImageStore.isValidItemID("a\\b"))
        XCTAssertFalse(CustomPetImageStore.isValidItemID("a b"))
        XCTAssertFalse(CustomPetImageStore.isValidItemID(String(repeating: "a", count: 81)))
    }

    func testSaveAndLoadLibraryWithReusedImageForSeveralMoods() {
        let dir = makeTemporaryDirectory()
        let dataA = makePNGData(color: .systemOrange, width: 30, height: 24)
        let dataB = makePNGData(color: .systemBlue, width: 20, height: 30)
        let library = CustomPetImageLibrary(
            items: [makeItem(id: "img-a", data: dataA), makeItem(id: "img-b", data: dataB)],
            assignments: [.happy: "img-a", .sad: "img-b", .calm: "img-a"]
        )
        XCTAssertTrue(CustomPetImageStore.saveLibrary(library, in: dir))
        XCTAssertTrue(FileManager.default.fileExists(atPath: CustomPetImageStore.manifestURL(in: dir).path))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.map { $0.id }, ["img-a", "img-b"])
        XCTAssertEqual(loaded.items[0].data, dataA)
        XCTAssertEqual(loaded.items[1].data, dataB)
        XCTAssertEqual(loaded.assignments, [.happy: "img-a", .sad: "img-b", .calm: "img-a"])
        XCTAssertNil(loaded.assignments[.verySad])

        let images = CustomPetImageStore.loadSavedImages(in: dir)
        XCTAssertEqual(Set(images.keys), Set([Mood.happy, Mood.sad, Mood.calm]))
        XCTAssertNotNil(images[.happy])
        XCTAssertNotNil(images[.sad])
        XCTAssertNotNil(images[.calm])
    }

    func testSaveLibraryRemovesUnreferencedImagesAndLegacyFiles() {
        let dir = makeTemporaryDirectory()
        let dataA = makePNGData(color: .systemOrange)
        let dataB = makePNGData(color: .systemPurple)
        let first = CustomPetImageLibrary(
            items: [makeItem(id: "img-a", data: dataA), makeItem(id: "img-b", data: dataB)],
            assignments: [.happy: "img-a"]
        )
        XCTAssertTrue(CustomPetImageStore.saveLibrary(first, in: dir))
        // Simulate legacy files present after an older build
        let legacyData = makePNGData(color: .systemGreen)
        try! legacyData.write(to: CustomPetImageStore.legacyImageURL(in: dir))
        try! legacyData.write(to: CustomPetImageStore.legacyPerMoodImageURL(for: .sad, in: dir))

        let second = CustomPetImageLibrary(
            items: [makeItem(id: "img-b", data: dataB)],
            assignments: [.calm: "img-b"]
        )
        XCTAssertTrue(CustomPetImageStore.saveLibrary(second, in: dir))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.map { $0.id }, ["img-b"])
        XCTAssertEqual(loaded.assignments, [.calm: "img-b"])
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.itemURL(id: "img-a", in: dir).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: CustomPetImageStore.itemURL(id: "img-b", in: dir).path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.legacyImageURL(in: dir).path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.legacyPerMoodImageURL(for: .sad, in: dir).path))
    }

    func testLibraryLoadIgnoresInvalidItemsAndDanglingAssignments() {
        let dir = makeTemporaryDirectory()
        let data = makePNGData(color: .systemOrange)
        let library = CustomPetImageLibrary(
            items: [makeItem(id: "img-ok", data: data), makeItem(id: "../bad", data: data)],
            assignments: [.happy: "img-ok", .sad: "missing-id"]
        )
        XCTAssertTrue(CustomPetImageStore.saveLibrary(library, in: dir))
        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.map { $0.id }, ["img-ok"])
        XCTAssertEqual(loaded.assignments, [.happy: "img-ok"])
        XCTAssertNil(loaded.assignments[.sad])
    }

    func testLegacySingleImageMapsToAllMoodsAndMigratesOnSave() {
        let dir = makeTemporaryDirectory()
        let legacyData = makePNGData(color: .systemGreen, width: 24, height: 24)
        try! legacyData.write(to: CustomPetImageStore.legacyImageURL(in: dir))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.count, 1)
        XCTAssertEqual(loaded.items[0].data, legacyData)
        XCTAssertEqual(loaded.assignments.count, Mood.allCases.count)
        for mood in Mood.allCases {
            XCTAssertEqual(loaded.assignments[mood], loaded.items[0].id)
        }
        let images = CustomPetImageStore.loadSavedImages(in: dir)
        XCTAssertEqual(images.count, Mood.allCases.count)

        XCTAssertTrue(CustomPetImageStore.saveLibrary(loaded, in: dir))
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.legacyImageURL(in: dir).path))
        let reloaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(reloaded.items.count, 1)
        XCTAssertEqual(reloaded.assignments.count, Mood.allCases.count)
    }

    func testLegacyPerMoodFilesMigrateAndDeduplicateIdenticalData() {
        let dir = makeTemporaryDirectory()
        let dataA = makePNGData(color: .systemOrange)
        let dataB = makePNGData(color: .systemBlue)
        try! dataA.write(to: CustomPetImageStore.legacyPerMoodImageURL(for: .happy, in: dir))
        try! dataA.write(to: CustomPetImageStore.legacyPerMoodImageURL(for: .superHappy, in: dir))
        try! dataB.write(to: CustomPetImageStore.legacyPerMoodImageURL(for: .calm, in: dir))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.count, 2)
        XCTAssertEqual(loaded.assignments[.happy], loaded.assignments[.superHappy])
        XCTAssertNotEqual(loaded.assignments[.happy], loaded.assignments[.calm])
        XCTAssertNil(loaded.assignments[.sad])
        XCTAssertNil(loaded.assignments[.verySad])
    }

    func testSaveLibraryFailsWhenDirectoryIsAFile() {
        let dir = makeTemporaryDirectory()
        let notDirectory = dir.appendingPathComponent("not-a-directory")
        try! Data("x".utf8).write(to: notDirectory)
        let library = CustomPetImageLibrary(
            items: [makeItem(id: "img-a", data: makePNGData(color: .systemOrange))],
            assignments: [.happy: "img-a"]
        )
        XCTAssertFalse(CustomPetImageStore.saveLibrary(library, in: notDirectory))
    }

    func testRemoveAllSavedImagesClearsLibraryManifestAndLegacy() {
        let dir = makeTemporaryDirectory()
        let data = makePNGData(color: .systemOrange)
        let library = CustomPetImageLibrary(
            items: [makeItem(id: "img-a", data: data)],
            assignments: [.happy: "img-a"]
        )
        XCTAssertTrue(CustomPetImageStore.saveLibrary(library, in: dir))
        try! data.write(to: CustomPetImageStore.legacyImageURL(in: dir))

        CustomPetImageStore.removeAllSavedImages(in: dir)
        XCTAssertTrue(CustomPetImageStore.loadLibrary(in: dir).items.isEmpty)
        XCTAssertTrue(CustomPetImageStore.loadSavedImages(in: dir).isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.libraryDirectoryURL(in: dir).path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.manifestURL(in: dir).path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.legacyImageURL(in: dir).path))
    }

    func testAddItemsPersistsImmediatelyWithoutChangingSavedAssignments() {
        let dir = makeTemporaryDirectory()
        let dataA = makePNGData(color: .systemOrange, width: 30, height: 24)
        let dataB = makePNGData(color: .systemBlue, width: 24, height: 30)
        let dataC = makePNGData(color: .systemTeal, width: 28, height: 28)
        let initial = CustomPetImageLibrary(
            items: [makeItem(id: "img-a", data: dataA)],
            assignments: [.happy: "img-a", .calm: "img-a"]
        )
        XCTAssertTrue(CustomPetImageStore.saveLibrary(initial, in: dir))

        XCTAssertTrue(CustomPetImageStore.addItems([
            makeItem(id: "img-b", data: dataB),
            makeItem(id: "img-c", data: dataC)
        ], in: dir))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.map { $0.id }, ["img-a", "img-b", "img-c"])
        XCTAssertEqual(loaded.items[1].data, dataB)
        XCTAssertEqual(loaded.items[2].data, dataC)
        XCTAssertEqual(loaded.assignments, [.happy: "img-a", .calm: "img-a"])
        XCTAssertNil(loaded.assignments[.sad])
        XCTAssertTrue(FileManager.default.fileExists(atPath: CustomPetImageStore.itemURL(id: "img-b", in: dir).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: CustomPetImageStore.itemURL(id: "img-c", in: dir).path))
        XCTAssertEqual(Set(CustomPetImageStore.loadSavedImages(in: dir).keys), Set([Mood.happy, Mood.calm]))
    }

    func testAddItemsMigratesLegacyLibraryAndKeepsLegacyAssignments() {
        let dir = makeTemporaryDirectory()
        let legacyData = makePNGData(color: .systemGreen, width: 24, height: 24)
        let newData = makePNGData(color: .systemPurple, width: 26, height: 22)
        try! legacyData.write(to: CustomPetImageStore.legacyImageURL(in: dir))

        XCTAssertTrue(CustomPetImageStore.addItems([makeItem(id: "img-new", data: newData)], in: dir))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.count, 2)
        XCTAssertEqual(loaded.items.last?.id, "img-new")
        XCTAssertEqual(loaded.items.last?.data, newData)
        XCTAssertEqual(loaded.assignments.count, Mood.allCases.count)
        let legacyID = loaded.assignments[.happy]
        XCTAssertNotNil(legacyID)
        XCTAssertNotEqual(legacyID, "img-new")
        for mood in Mood.allCases {
            XCTAssertEqual(loaded.assignments[mood], legacyID)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.legacyImageURL(in: dir).path))
    }

    func testAddItemsRejectsInvalidIDsWithoutWriting() {
        let dir = makeTemporaryDirectory()
        let data = makePNGData(color: .systemOrange)
        XCTAssertFalse(CustomPetImageStore.addItems([makeItem(id: "../bad", data: data)], in: dir))
        XCTAssertTrue(CustomPetImageStore.loadLibrary(in: dir).items.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.manifestURL(in: dir).path))
    }

    func testAddItemsRollsBackWrittenFilesWhenManifestOrFileWriteFails() {
        let dir = makeTemporaryDirectory()
        let dataA = makePNGData(color: .systemOrange)
        let dataB = makePNGData(color: .systemBlue)
        let dataC = makePNGData(color: .systemTeal)
        XCTAssertTrue(CustomPetImageStore.saveLibrary(
            CustomPetImageLibrary(items: [makeItem(id: "img-a", data: dataA)], assignments: [.happy: "img-a"]),
            in: dir
        ))
        // Make one destination path a directory so writing that PNG fails after an earlier item succeeds
        let blockedURL = CustomPetImageStore.itemURL(id: "img-blocked", in: dir)
        try! FileManager.default.createDirectory(at: blockedURL, withIntermediateDirectories: true)

        XCTAssertFalse(CustomPetImageStore.addItems([
            makeItem(id: "img-first", data: dataB),
            makeItem(id: "img-blocked", data: dataC)
        ], in: dir))

        let loaded = CustomPetImageStore.loadLibrary(in: dir)
        XCTAssertEqual(loaded.items.map { $0.id }, ["img-a"])
        XCTAssertEqual(loaded.assignments, [.happy: "img-a"])
        XCTAssertFalse(FileManager.default.fileExists(atPath: CustomPetImageStore.itemURL(id: "img-first", in: dir).path))
    }

    func testCustomImageStringsAndAccessibilityValue() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        XCTAssertEqual(en.chooseCustomImage, "Custom Images…")
        XCTAssertEqual(zh.chooseCustomImage, "自定义图片…")
        XCTAssertEqual(en.useBuiltInCat, "Use Built-in Cat")
        XCTAssertEqual(zh.useBuiltInCat, "恢复默认猫咪")
        XCTAssertEqual(en.customImageEditorTitle, "Custom Pet Images")
        XCTAssertEqual(zh.customImageEditorTitle, "自定义宠物图片")
        XCTAssertEqual(en.customImageEditorHint, "Switch moods at the top, click an image to set it for the current mood, or right-click any image to assign it to any mood.")
        XCTAssertEqual(zh.customImageEditorHint, "顶部切换心情，点击图库图片可设为当前情绪的图片，右键可设置成任意情绪的图片。")
        XCTAssertEqual(en.customImageEditorCurrentImageLabel(.happy), "Happy · Current image")
        XCTAssertEqual(zh.customImageEditorCurrentImageLabel(.happy), "快乐 · 当前图片")
        XCTAssertEqual(en.customImageEditorClearCurrentButton, "Use Built-in Cat for This Mood")
        XCTAssertEqual(zh.customImageEditorClearCurrentButton, "此情绪使用内置猫咪")
        XCTAssertEqual(en.customImageEditorLibraryTitle(count: 3), "Image Library (3)")
        XCTAssertEqual(zh.customImageEditorLibraryTitle(count: 3), "图片库（3）")
        XCTAssertEqual(en.customImageEditorAddButton, "Add Images…")
        XCTAssertEqual(en.customImageEditorLibraryHint, "Click an image to set it for the current mood, or right-click to assign it to any mood. Added images are saved immediately; mood assignments take effect when you click Save Changes.")
        XCTAssertEqual(zh.customImageEditorLibraryHint, "点击图片设为当前情绪的图片，右键可设为任意情绪；添加图片会立即保存到图库，情绪分配点「保存更改」后生效。")
        XCTAssertEqual(zh.customImageEditorAddButton, "添加图片…")
        XCTAssertEqual(en.customImageEditorSetAsHeader, "Set as Mood Image")
        XCTAssertEqual(en.customImageEditorAssignToMood(.happy), "Set as Happy image")
        XCTAssertEqual(zh.customImageEditorAssignToMood(.happy), "设为「快乐」图片")
        XCTAssertEqual(en.customImageEditorRemoveFromLibrary, "Remove from Library")
        XCTAssertEqual(zh.customImageEditorRemoveFromLibrary, "从图库移除")
        XCTAssertEqual(en.customImageEditorImportSkipped(count: 2), "Skipped 2 unreadable image(s).")
        XCTAssertEqual(en.customImageAppliedBubble, "Custom images updated~")
        XCTAssertEqual(en.customImageFailedBubble, "Couldn't read that image, try another~")
        XCTAssertEqual(en.customImageSaveFailedBubble, "Couldn't save the images, try again~")
        XCTAssertEqual(en.petAccessibilityValue(mood: .happy, coat: .cream, isResting: false, hasCustomImage: true),
                       "Custom image, Mood: Happy")
        XCTAssertEqual(zh.petAccessibilityValue(mood: .verySad, coat: .cream, isResting: true, hasCustomImage: true),
                       "自定义图片，心情：正在打盹")
        XCTAssertTrue(en.petAccessibilityHelp.contains("custom image"))
        XCTAssertTrue(zh.petAccessibilityHelp.contains("自定义图片"))
    }
}

final class PetSettingsTests: XCTestCase {
    func testSettingsStringsAreBilingual() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        XCTAssertEqual(en.settingsTitle, "Settings…")
        XCTAssertEqual(zh.settingsTitle, "设置…")
        XCTAssertEqual(en.settingsWindowTitle, "DeskPet Settings")
        XCTAssertEqual(zh.settingsTabMoodAppearance, "心情与外观")
        XCTAssertEqual(en.settingsTabMoodAppearance, "Mood & Appearance")
        XCTAssertEqual(en.settingsTabCustomImages, "Custom Images")
        XCTAssertEqual(zh.settingsTabCustomImages, "自定义图片")
        XCTAssertEqual(en.settingsTabDesktop, "Desktop")
        XCTAssertEqual(en.settingsTabFocus, "Focus & Reminders")
        XCTAssertEqual(en.settingsTabNotifications, "Notifications")
        XCTAssertEqual(zh.settingsTabNotifications, "通知")
        XCTAssertEqual(en.settingsTabGeneral, "General")
        XCTAssertEqual(en.settingsSectionSystemNotifications, "System Notifications")
        XCTAssertEqual(en.settingsSystemNotificationsSwitch, "Use system notifications")
        XCTAssertEqual(en.customImageEditorSaveChangesButton, "Save Changes")
        XCTAssertEqual(zh.customImageEditorSaveChangesButton, "保存更改")
        XCTAssertEqual(en.customImageEditorRevertButton, "Revert")
        XCTAssertEqual(zh.customImageEditorRevertButton, "还原")
        XCTAssertEqual(SystemNotificationPrefs.enabledKey, "deskpet.notifications.enabled")
        XCTAssertEqual(en.settingsMoodValue(.happy, value: 70, auto: true), "Happy · 70/100 · auto")
        XCTAssertEqual(zh.settingsMoodValue(.happy, value: 70, auto: true), "快乐 · 70/100 · 每日自动")
        XCTAssertEqual(en.settingsMoodValue(.calm, value: 50, auto: false), "Calm · 50/100")
        XCTAssertEqual(en.settingsSectionMood, "Mood")
        XCTAssertEqual(en.settingsSectionAppearance, "Appearance")
        XCTAssertEqual(en.settingsSectionEdge, "Screen Edges")
        XCTAssertEqual(en.settingsSectionNap, "Doze When Idle")
        XCTAssertEqual(en.settingsSectionPomodoro, "Pomodoro")
        XCTAssertEqual(en.settingsSectionSitting, "Sitting Reminder")
        XCTAssertEqual(en.settingsSectionLanguage, "Language")
        XCTAssertEqual(en.settingsSectionPosition, "Position")
        XCTAssertEqual(en.settingsSectionAbout, "About")
        XCTAssertEqual(en.settingsStatus, "Status")
        XCTAssertEqual(zh.settingsLanguageLabel, "界面语言")
        XCTAssertEqual(en.settingsLanguageLabel, "Interface language")
        XCTAssertEqual(en.settingsPrivacyNote.contains("No network"), true)
        XCTAssertEqual(zh.settingsPrivacyNote.contains("不联网"), true)
        XCTAssertEqual(en.pomodoroMenuLabel, "Pomodoro")
        XCTAssertEqual(zh.sittingReminderLabel, "久坐提醒")
        XCTAssertEqual(WindowPrefs.scalePresets, [0.5, 0.7, 1.0, 1.4, 1.8])
        let values = [
            zh.settingsWindowTitle, en.settingsWindowTitle,
            zh.settingsTabMoodAppearance, en.settingsTabMoodAppearance,
            zh.settingsTabCustomImages, en.settingsTabCustomImages,
            zh.settingsTabDesktop, en.settingsTabDesktop,
            zh.settingsTabFocus, en.settingsTabFocus,
            zh.settingsTabNotifications, en.settingsTabNotifications,
            zh.settingsTabGeneral, en.settingsTabGeneral,
            zh.settingsPageMoodSubtitle, en.settingsPageMoodSubtitle,
            zh.settingsPageCustomImagesSubtitle, en.settingsPageCustomImagesSubtitle,
            zh.settingsPageDesktopSubtitle, en.settingsPageDesktopSubtitle,
            zh.settingsPageFocusSubtitle, en.settingsPageFocusSubtitle,
            zh.settingsPageNotificationsSubtitle, en.settingsPageNotificationsSubtitle,
            zh.settingsPageGeneralSubtitle, en.settingsPageGeneralSubtitle,
            zh.settingsNotificationsOff, en.settingsNotificationsOff,
            zh.settingsNotificationsPending, en.settingsNotificationsPending,
            zh.settingsNotificationsOn, en.settingsNotificationsOn,
            zh.settingsNotificationsDenied, en.settingsNotificationsDenied,
            zh.settingsManualMoodHint, en.settingsManualMoodHint,
            zh.settingsCustomImagesNote, en.settingsCustomImagesNote,
            zh.settingsEdgeNote, en.settingsEdgeNote,
            zh.settingsNapNote, en.settingsNapNote,
            zh.settingsPomodoroNote, en.settingsPomodoroNote,
            zh.settingsSittingNote, en.settingsSittingNote,
            zh.settingsResetPositionNote, en.settingsResetPositionNote,
            zh.settingsPrivacyNote, en.settingsPrivacyNote,
            zh.pomodoroMenuLabel, en.pomodoroMenuLabel,
            zh.sittingReminderLabel, en.sittingReminderLabel,
        ]
        XCTAssertTrue(values.allSatisfy { !$0.isEmpty })
    }
}

final class SystemNotificationPrefsTests: XCTestCase {
    func testSystemNotificationPrefsDefaultOffAndPersist() {
        let suiteName = "deskpet.tests.notifications.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        XCTAssertFalse(SystemNotificationPrefs.loadEnabled(from: defaults))
        SystemNotificationPrefs.saveEnabled(true, to: defaults)
        XCTAssertTrue(SystemNotificationPrefs.loadEnabled(from: defaults))
        SystemNotificationPrefs.saveEnabled(false, to: defaults)
        XCTAssertFalse(SystemNotificationPrefs.loadEnabled(from: defaults))
        XCTAssertEqual(SystemNotificationPrefs.enabledKey, "deskpet.notifications.enabled")
    }
}

// MARK: - 低权限生命感反馈

final class PetPresenceTests: XCTestCase {
    func testGazeTargetPointsTowardNearbyCursorAndClamps() {
        let center = NSPoint(x: 100, y: 100)
        let right = PetPresence.gazeTarget(mouse: NSPoint(x: 100 + 300, y: 100), petCenter: center, scale: 1, rotation: 0)
        XCTAssertEqual(right.x, 1, accuracy: 1e-6)
        XCTAssertEqual(right.y, 0, accuracy: 1e-6)

        let near = PetPresence.gazeTarget(mouse: NSPoint(x: 100 + 105, y: 100 + 105), petCenter: center, scale: 1, rotation: 0)
        XCTAssertGreaterThan(near.x, 0.4)
        XCTAssertGreaterThan(near.y, 0.4)
    }

    func testGazeTargetIgnoresDeadZoneAndFarCursor() {
        let center = NSPoint(x: 100, y: 100)
        XCTAssertEqual(PetPresence.gazeTarget(mouse: NSPoint(x: 105, y: 100), petCenter: center, scale: 1, rotation: 0), .zero)
        let far = PetPresence.gazeTarget(mouse: NSPoint(x: 100 + PetPresence.noticeDistance + 20, y: 100),
                                         petCenter: center, scale: 1, rotation: 0)
        XCTAssertEqual(far, .zero)
    }

    func testGazeTargetAccountsForRotatedSeatedPet() {
        let center = NSPoint(x: 100, y: 100)
        let local = PetPresence.gazeTarget(mouse: NSPoint(x: 100 + 300, y: 100),
                                           petCenter: center, scale: 1, rotation: .pi / 2)
        XCTAssertEqual(local.x, 0, accuracy: 1e-6)
        XCTAssertEqual(local.y, -1, accuracy: 1e-6, "pet rotated +90° should see a screen-right cursor as local down")
    }

    func testGazeSmoothingMovesPartwayAndConverges() {
        let current = GazeDirection.zero
        let target = GazeDirection(x: 1, y: 0)
        XCTAssertEqual(PetPresence.smoothGaze(current: current, target: target, dt: 0), current)
        let step = PetPresence.smoothGaze(current: current, target: target, dt: 0.05)
        XCTAssertGreaterThan(step.x, 0.2)
        XCTAssertLessThan(step.x, 0.95)
        var value = current
        for _ in 0..<120 {
            value = PetPresence.smoothGaze(current: value, target: target, dt: 1.0 / 30.0)
        }
        XCTAssertEqual(value.x, 1, accuracy: 0.01)
    }

    func testPatWiggleAndFocusAnticipationStartEndAtRest() {
        let patStart = PetPresence.patWiggle(progress: 0)
        let patEnd = PetPresence.patWiggle(progress: 1)
        XCTAssertEqual(patStart.rotation, 0, accuracy: 1e-6)
        XCTAssertEqual(patStart.scaleX, 1, accuracy: 1e-6)
        XCTAssertEqual(patEnd.rotation, 0, accuracy: 1e-6)
        XCTAssertEqual(patEnd.scaleX, 1, accuracy: 1e-6)
        let patMid = PetPresence.patWiggle(progress: 0.25)
        XCTAssertGreaterThan(abs(patMid.rotation), 0.01)
        XCTAssertGreaterThan(patMid.scaleX, 1)

        let focusStart = PetPresence.focusAnticipation(progress: 0)
        let focusEnd = PetPresence.focusAnticipation(progress: 1)
        XCTAssertEqual(focusStart.scaleX, 1, accuracy: 1e-6)
        XCTAssertEqual(focusEnd.scaleX, 1, accuracy: 1e-6)
        let focusMid = PetPresence.focusAnticipation(progress: 0.25)
        XCTAssertGreaterThan(focusMid.scaleX, 1)
        XCTAssertLessThan(focusMid.scaleY, 1)
    }

    func testGazeFollowPreferenceDefaultsOnAndPersists() {
        let key = "deskpet.window.gazeFollow"
        let defaults = UserDefaults.standard
        let hadValue = defaults.object(forKey: key) != nil
        let oldValue = defaults.bool(forKey: key)
        defer {
            if hadValue { defaults.set(oldValue, forKey: key) } else { defaults.removeObject(forKey: key) }
        }
        defaults.removeObject(forKey: key)
        XCTAssertTrue(WindowPrefs.loadGazeFollow())
        WindowPrefs.saveGazeFollow(false)
        XCTAssertFalse(WindowPrefs.loadGazeFollow())
        XCTAssertTrue(WindowPrefs.loadGazeFollow() == false)
    }
}


// MARK: - 自定义动图（GIF / APNG）

final class CustomPetAnimationTests: XCTestCase {
    private func makeFrame(rect: CGRect, color: CGColor) -> CGImage {
        let width = 100, height = 100
        let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                            space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.clear(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setFillColor(color)
        ctx.fill(rect)
        return ctx.makeImage()!
    }

    private func makeAnimatedData(type: UTType, ext: String, delay: Double = 0.12) -> Data? {
        let frame1 = makeFrame(rect: CGRect(x: 20, y: 20, width: 60, height: 60),
                               color: CGColor(red: 1, green: 0.2, blue: 0.2, alpha: 1))
        let frame2 = makeFrame(rect: CGRect(x: 30, y: 30, width: 40, height: 40),
                               color: CGColor(red: 0.2, green: 0.6, blue: 1, alpha: 1))
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, type.identifier as CFString, 2, nil) else { return nil }
        let options: [CFString: Any]
        if ext == "gif" {
            options = [kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: delay,
                kCGImagePropertyGIFUnclampedDelayTime: delay,
                kCGImagePropertyGIFLoopCount: 0,
            ]]
        } else {
            options = [kCGImagePropertyPNGDictionary: [
                kCGImagePropertyAPNGDelayTime: delay,
                kCGImagePropertyAPNGUnclampedDelayTime: delay,
                kCGImagePropertyAPNGLoopCount: 0,
            ]]
        }
        CGImageDestinationAddImage(dest, frame1, options as CFDictionary)
        CGImageDestinationAddImage(dest, frame2, options as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }

    private func verifyAnimation(ext: String, type: UTType) {
        guard let data = makeAnimatedData(type: type, ext: ext) else {
            return XCTFail("failed to generate \(ext) sample")
        }
        guard let animation = CustomPetAnimationLoader.load(data: data, fileExtension: ext) else {
            return XCTFail("failed to decode \(ext) animation")
        }
        XCTAssertEqual(animation.frames.count, 2)
        XCTAssertEqual(animation.frames[0].duration, 0.12, accuracy: 0.03)
        XCTAssertLessThan(animation.trimmedSize.width, 100, "transparent margin should be trimmed")
        XCTAssertGreaterThan(animation.trimmedSize.width, 50)
        XCTAssertEqual(animation.frameIndex(at: 0), 0)
        XCTAssertEqual(animation.frameIndex(at: 0.13), 1)
        XCTAssertEqual(animation.frameIndex(at: 0.25), 0, "animation loops back to first frame")
    }

    func testGIFAnimationDecodeTrimDelayAndLoop() {
        verifyAnimation(ext: "gif", type: .gif)
    }

    func testAPNGAnimationDecodeTrimDelayAndLoop() {
        verifyAnimation(ext: "png", type: .png)
    }

    func testAnimatedImportPersistReloadAndAssets() throws {
        let workDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("deskpet-anim-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: workDir) }

        guard let gifData = makeAnimatedData(type: .gif, ext: "gif") else {
            return XCTFail("failed to generate gif sample")
        }
        let sourceURL = workDir.appendingPathComponent("pet.gif")
        try gifData.write(to: sourceURL)

        guard let imported = CustomPetImageStore.importImage(from: sourceURL) else {
            return XCTFail("importImage returned nil for animated GIF")
        }
        XCTAssertEqual(imported.fileExtension, "gif")
        XCTAssertEqual(imported.animation?.frames.count, 2)
        XCTAssertFalse(imported.data.isEmpty)

        let item = CustomPetImageLibraryItem(id: "anim-1", data: imported.data, image: imported.image,
                                             animation: imported.animation, fileExtension: imported.fileExtension)
        let storeDir = workDir.appendingPathComponent("store", isDirectory: true)
        XCTAssertTrue(CustomPetImageStore.addItems([item], in: storeDir))
        XCTAssertTrue(FileManager.default.fileExists(
            atPath: CustomPetImageStore.itemURL(id: "anim-1", in: storeDir, fileExtension: "gif").path))
        XCTAssertTrue(CustomPetImageStore.saveLibrary(
            CustomPetImageLibrary(items: [item], assignments: [.happy: "anim-1"]), in: storeDir))

        let loaded = CustomPetImageStore.loadLibrary(in: storeDir)
        XCTAssertEqual(loaded.items.count, 1)
        XCTAssertTrue(loaded.items[0].isAnimated)
        XCTAssertEqual(loaded.items[0].animation?.frames.count, 2)
        let assets = CustomPetImageStore.loadSavedAssets(in: storeDir)
        XCTAssertEqual(assets.animations[.happy]?.frames.count, 2)
        XCTAssertNotNil(assets.images[.happy])
    }

    func testStaticPNGImportStillUsesStaticPNGPath() throws {
        let workDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("deskpet-static-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: workDir) }
        let cg = makeFrame(rect: CGRect(x: 10, y: 10, width: 40, height: 30),
                           color: CGColor(red: 0.2, green: 1, blue: 0.3, alpha: 1))
        let data = NSMutableData()
        let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, cg, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        let url = workDir.appendingPathComponent("static.png")
        try (data as Data).write(to: url)
        let imported = CustomPetImageStore.importImage(from: url)
        XCTAssertNotNil(imported)
        XCTAssertNil(imported?.animation)
        XCTAssertEqual(imported?.fileExtension, "png")
    }

    func testFrameIndexHandlesNegativeAndExactBoundaries() {
        let frame1 = CustomPetAnimation.Frame(image: NSImage(size: NSSize(width: 10, height: 10)), duration: 0.5)
        let frame2 = CustomPetAnimation.Frame(image: NSImage(size: NSSize(width: 10, height: 10)), duration: 0.5)
        let animation = CustomPetAnimation(frames: [frame1, frame2])
        XCTAssertEqual(animation.totalDuration, 1.0, accuracy: 0.001)
        XCTAssertEqual(animation.frameIndex(at: -0.1), 1)
        XCTAssertEqual(animation.frameIndex(at: 0.0), 0)
        XCTAssertEqual(animation.frameIndex(at: 0.5), 1)
        XCTAssertEqual(animation.frameIndex(at: 1.0), 0)
    }
}

// MARK: - 内置示例宠物包

final class MochiSamplePackTests: XCTestCase {
    private var repoMochiDirectory: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("docs/sample-packs/mochi", isDirectory: true)
    }

    func testMochiPackLoadsAllAssetsOfflineWithMoodMapping() {
        guard let loaded = MochiSamplePack.load(from: repoMochiDirectory) else {
            return XCTFail("bundled Mochi sample assets failed to load")
        }
        XCTAssertEqual(loaded.count, 6)
        let byFile = Dictionary(uniqueKeysWithValues: loaded.map { ($0.entry.fileName, $0) })
        XCTAssertEqual(byFile["mochi-super-happy.png"]?.entry.mood, .superHappy)
        XCTAssertEqual(byFile["mochi-happy-bounce.gif"]?.entry.mood, .happy)
        XCTAssertEqual(byFile["mochi-calm.png"]?.entry.mood, .calm)
        XCTAssertEqual(byFile["mochi-sad.png"]?.entry.mood, .sad)
        XCTAssertEqual(byFile["mochi-very-sad.png"]?.entry.mood, .verySad)
        XCTAssertNil(byFile["mochi-happy.png"]?.entry.mood)
        let gif = byFile["mochi-happy-bounce.gif"]?.imported
        XCTAssertEqual(gif?.fileExtension, "gif")
        XCTAssertEqual(gif?.animation?.frames.count, 8)
        for name in ["mochi-super-happy.png", "mochi-happy.png", "mochi-calm.png", "mochi-sad.png", "mochi-very-sad.png"] {
            let imported = byFile[name]?.imported
            XCTAssertEqual(imported?.fileExtension, "png")
            XCTAssertNil(imported?.animation)
            XCTAssertFalse(imported?.data.isEmpty ?? true)
        }
    }

    func testMochiPackFailsGracefullyWhenDirectoryMissingOrIncomplete() throws {
        XCTAssertNil(MochiSamplePack.load(from: nil))
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("deskpet-missing-pack-\(UUID().uuidString)", isDirectory: true)
        XCTAssertNil(MochiSamplePack.load(from: missing))

        let incomplete = FileManager.default.temporaryDirectory
            .appendingPathComponent("deskpet-incomplete-pack-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: incomplete, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: incomplete) }
        let source = repoMochiDirectory.appendingPathComponent("mochi-calm.png")
        try FileManager.default.copyItem(at: source, to: incomplete.appendingPathComponent("mochi-calm.png"))
        XCTAssertNil(MochiSamplePack.load(from: incomplete), "incomplete pack must not partially import")
    }

    func testMochiPackLocalizedSampleStrings() {
        let zh = Strings(language: .simplifiedChinese)
        let en = Strings(language: .english)
        XCTAssertEqual(zh.customImageEditorSamplePackButton, "添加示例包")
        XCTAssertEqual(en.customImageEditorSamplePackButton, "Add Sample Pack")
        XCTAssertFalse(zh.customImageEditorSamplePackTooltip.isEmpty)
        XCTAssertFalse(en.customImageEditorSamplePackTooltip.isEmpty)
        XCTAssertTrue(zh.customImageEditorSamplePackAdded(newCount: 6, appliedCount: 5).contains("6"))
        XCTAssertTrue(en.customImageEditorSamplePackAdded(newCount: 6, appliedCount: 5).contains("5"))
        XCTAssertFalse(zh.customImageEditorSamplePackUpToDate.isEmpty)
        XCTAssertFalse(en.customImageEditorSamplePackUpToDate.isEmpty)
        XCTAssertFalse(zh.customImageEditorSamplePackUnavailable.isEmpty)
        XCTAssertFalse(en.customImageEditorSamplePackSaveFailed.isEmpty)
    }
}
