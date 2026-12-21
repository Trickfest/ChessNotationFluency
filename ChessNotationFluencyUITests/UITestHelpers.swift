import XCTest

extension XCTestCase {
    @MainActor
    func element(in app: XCUIApplication, identifier: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(identifier: identifier)
            .firstMatch
    }

    @MainActor
    func tapSidebarDestination(
        _ title: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let tab = app.tabBars.buttons[title].firstMatch
        if tab.exists {
            tab.tap()
            return
        }
        let showSidebar = app.buttons["Show Sidebar"].firstMatch
        if showSidebar.exists, showSidebar.isHittable {
            showSidebar.tap()
        }
        #if os(macOS)
        // The Mac sidebar is an outline. Click the selectable cell, not
        // its static text or an identically named control in the detail pane.
        let cell = app.outlines["regular-sidebar"].cells
            .containing(.staticText, identifier: title).firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(cell.isHittable, file: file, line: line)
        cell.click()
        #else
        let destinationButton = app.buttons[title].firstMatch
        if destinationButton.waitForExistence(timeout: 1) {
            XCTAssertTrue(destinationButton.isHittable, file: file, line: line)
            destinationButton.tap()
            return
        }

        let destinationText = app.staticTexts[title].firstMatch
        XCTAssertTrue(destinationText.waitForExistence(timeout: 3), file: file, line: line)
        XCTAssertTrue(destinationText.isHittable, file: file, line: line)
        destinationText.tap()
        #endif
    }

    @MainActor
    func waitForValue(_ value: String, on element: XCUIElement, timeout: TimeInterval = 3) -> Bool {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}
