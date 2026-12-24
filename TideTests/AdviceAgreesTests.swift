import XCTest
@testable import Tide

/// Any food or drink can land beside any move in the same moment, so none of
/// them may assume a hard workout when the moves say to take it easier.
final class AdviceAgreesTests: XCTestCase {
    func testOnlyHardMomentsTalkAboutHardWorkouts() {
        for moment in Moment.allCases where moment.detail.intensity < 0.8 {
            for s in moment.content.nourish + moment.content.steep {
                let words = "\(s.name) \(s.action)".lowercased()
                for hard in ["train hard", "hard workout", "hard session", "hard effort", "big effort", "hot workout"] {
                    XCTAssertFalse(words.contains(hard), "\(moment): \(s.name)")
                }
            }
        }
    }
}
