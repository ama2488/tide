import XCTest
@testable import Tide

final class PopUpTests: XCTestCase {
    func testAlwaysLeavesSomePageShowing() {
        for screen in [667.0, 852.0, 956.0] {
            for height in [PopUpHeight.half, .points(400), .points(2000), .tall] {
                for expanded in [true, false] {
                    let tall = PopUpLayout.height(height, expanded: expanded, screen: CGFloat(screen))
                    XCTAssertLessThanOrEqual(tall, CGFloat(screen) - PopUpLayout.topGap)
                    XCTAssertGreaterThan(tall, 300)
                }
            }
        }
    }

    func testPullingDownShrinksThenCloses() {
        XCTAssertEqual(PopUpLayout.move(pulled: 140, expanded: true, canGrow: true), .shrink)
        XCTAssertEqual(PopUpLayout.move(pulled: 140, expanded: false, canGrow: true), .close)
        XCTAssertEqual(PopUpLayout.move(pulled: 30, expanded: false, canGrow: true), .stay)
    }

    func testPullingUpOnlyGrowsWhatCanGrow() {
        XCTAssertEqual(PopUpLayout.move(pulled: -80, expanded: false, canGrow: true), .grow)
        XCTAssertEqual(PopUpLayout.move(pulled: -80, expanded: false, canGrow: false), .stay)
        XCTAssertEqual(PopUpLayout.move(pulled: -80, expanded: true, canGrow: true), .stay)
    }

    @MainActor
    func testThePageUnderneathHoldsStillUntilThePopUpGoes() {
        let window = UIWindow(), sheet = UIView(), page = UIView(), list = UIScrollView()
        let pull = UIPanGestureRecognizer(), tap = UITapGestureRecognizer(), off = UIPanGestureRecognizer()
        off.isEnabled = false
        [pull, tap, off].forEach(sheet.addGestureRecognizer)
        window.addSubview(sheet)
        sheet.addSubview(list)
        list.addSubview(page)

        let hold = PageHoldView()
        page.addSubview(hold)
        XCTAssertFalse(pull.isEnabled)
        XCTAssertTrue(tap.isEnabled)
        XCTAssertTrue(list.panGestureRecognizer.isEnabled)

        hold.removeFromSuperview()
        XCTAssertTrue(pull.isEnabled)
        XCTAssertFalse(off.isEnabled, "it was off before the pop-up came")
    }
}
