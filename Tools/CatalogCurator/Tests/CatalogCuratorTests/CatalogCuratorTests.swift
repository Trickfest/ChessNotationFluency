import XCTest
@testable import CatalogCurator

final class CatalogCuratorTests: XCTestCase {
    func testAnonymizerRemovesPlayerIdentityButRetainsAuditableMetadata() {
        let source = """
        [Event "Rated Classical game"]
        [Site "https://lichess.org/AbCd1234"]
        [White "VisibleWhiteName"]
        [Black "VisibleBlackName"]
        [WhiteTitle "GM"]
        [BlackFideId "123456"]
        [Annotator "VisibleWhiteName"]
        [WhiteElo "2100"]
        [BlackElo "2050"]

        1. e4 e5 1-0
        """

        let sanitized = CatalogPGNAnonymizer.anonymize(source)

        XCTAssertTrue(sanitized.contains("[White \"White\"]"))
        XCTAssertTrue(sanitized.contains("[Black \"Black\"]"))
        XCTAssertTrue(sanitized.contains("[WhiteElo \"2100\"]"))
        XCTAssertTrue(sanitized.contains("[Site \"https://lichess.org/AbCd1234\"]"))
        XCTAssertFalse(sanitized.contains("VisibleWhiteName"))
        XCTAssertFalse(sanitized.contains("VisibleBlackName"))
        XCTAssertFalse(sanitized.contains("WhiteTitle"))
        XCTAssertFalse(sanitized.contains("BlackFideId"))
        XCTAssertFalse(sanitized.contains("Annotator"))
    }

    func testStableIdentifierComesFromCaseNormalizedLichessGameID() {
        XCTAssertEqual(
            CatalogPGNAnonymizer.stableIdentifier(sourceURL: "https://lichess.org/AbCd1234"),
            "cnf-abcd1234"
        )
    }
}
