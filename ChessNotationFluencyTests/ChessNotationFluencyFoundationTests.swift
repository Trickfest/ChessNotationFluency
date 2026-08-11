import XCTest
@testable import ChessNotationFluencyCore

final class ChessNotationFluencyFoundationTests: XCTestCase {
    func testCoreModuleIdentity() {
        XCTAssertEqual(
            ChessNotationFluencyFoundation.moduleName,
            "ChessNotationFluencyCore"
        )
        XCTAssertEqual(
            ChessNotationFluencyFoundation.linkedChessProduct,
            "ChessCore"
        )
    }
}
