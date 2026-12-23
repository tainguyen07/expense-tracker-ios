import XCTest

@MainActor
final class MainFlowTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launch()
    }

    func testKeepsTrackOfAnExpenseFromAddToUndo() {
        exploreSampleData()

        app.navigationBars["Expenses"].buttons["Add Expense"].tap()
        type("65000", into: "Amount in đồng")
        type("Team snacks", into: "Title")
        app.navigationBars["New Expense"].buttons["Save"].tap()
        waitFor(expense("Team snacks"))

        expense("Team snacks").tap()
        waitFor(app.buttons["Delete Expense"])
        app.buttons["Edit"].tap()
        type(" for Friday", into: "Title")
        app.navigationBars["Edit Expense"].buttons["Save"].tap()
        waitForNo(app.navigationBars["Edit Expense"])
        returnToListOnPhone()
        waitFor(expense("Team snacks for Friday"))

        app.buttons["Transportation"].firstMatch.tap()
        waitForNo(expense("Team snacks for Friday"))
        app.buttons["Transportation"].firstMatch.tap()
        waitFor(expense("Team snacks for Friday"))

        expense("Team snacks for Friday").tap()
        app.buttons["Delete Expense"].tap()
        app.buttons["Undo"].tap()
        waitFor(expense("Team snacks for Friday"))

        expense("Team snacks for Friday").tap()
        app.buttons["Delete Expense"].tap()
        waitForNo(expense("Team snacks for Friday"))
    }

    func testSaysThatTheSampleIsNotKeptAndOffersAnAccount() {
        exploreSampleData()

        waitFor(app.staticTexts["Changes here are not kept."])
        app.buttons["Create an Account"].tap()
        waitFor(app.buttons["Explore Sample Data"])
    }

    private func exploreSampleData() {
        let explore = app.buttons["Explore Sample Data"]
        if !explore.waitForExistence(timeout: 20) {
            app.buttons["Account"].firstMatch.tap()
            app.buttons["Sign Out"].tap()
        }
        waitFor(explore)
        explore.tap()
        waitFor(expense("Lunch with Minh"))
    }

    private func expense(_ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title + ",")).firstMatch
    }

    private func type(_ text: String, into name: String) {
        let field = app.textFields[name]
        waitFor(field)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
        field.typeText(text)
    }

    private func returnToListOnPhone() {
        let back = app.navigationBars.buttons["Expenses"]
        if back.exists { back.tap() }
    }

    private func waitFor(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 20), "\(element) did not appear", line: line)
    }

    private func waitForNo(_ element: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(element.waitForNonExistence(timeout: 20), "\(element) did not go away", line: line)
    }
}
