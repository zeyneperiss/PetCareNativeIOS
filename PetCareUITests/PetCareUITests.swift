import XCTest

final class PetCareUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    func testCustomerPetCareFlowPersistsAfterRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-test-store", "--business-demo"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Müşteriler"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Müşteriler"].tap()
        app.buttons["customers.add"].tap()
        XCTAssertFalse(app.buttons["form.save"].isEnabled)
        let name = app.textFields["customer.name"]
        name.tap(); name.typeText("Ada Deneme")
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.staticTexts["Ada Deneme"].waitForExistence(timeout: 5))
        app.staticTexts["Ada Deneme"].firstMatch.tap()
        app.buttons["customer.addPet"].tap()
        let petName = app.textFields["pet.name"]
        petName.tap(); petName.typeText("Pamuk Deneme")
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.staticTexts["Pamuk Deneme"].waitForExistence(timeout: 5))
        app.staticTexts["Pamuk Deneme"].firstMatch.tap()
        app.buttons["pet.addCare"].tap()
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.staticTexts["Yıkama & tıraş"].waitForExistence(timeout: 5))
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Pamuk Deneme"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Müşteriler"].tap()
        XCTAssertTrue(app.staticTexts["Ada Deneme"].waitForExistence(timeout: 5))
    }

    func testEditingThenCancelLeavesCustomerUnchanged() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-test-store", "--business-demo"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Müşteriler"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Müşteriler"].tap()
        app.staticTexts["Elif Yılmaz"].firstMatch.tap()
        app.buttons["customer.edit"].tap()
        let field = app.textFields["customer.name"]
        field.tap()
        field.typeText(" Deneme")
        app.buttons["form.cancel"].tap()
        XCTAssertTrue(app.staticTexts["Elif Yılmaz"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Elif Yılmaz Deneme"].exists)
    }

    func testPersonalOwnerCareAndFoodTrackingPersistWithoutBusiness() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-test-store"]
        app.launch()
        XCTAssertTrue(app.buttons["workspace.personal"].waitForExistence(timeout: 15))
        capture("01 Kullanım seçimi", app: app)
        app.buttons["workspace.personal"].tap()
        XCTAssertTrue(app.buttons["personal.firstPet"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.buttons["Müşteriler"].exists)
        app.buttons["personal.firstPet"].tap()
        XCTAssertFalse(app.buttons["form.save"].isEnabled)
        let petName = app.textFields["personal.petName"]
        petName.tap(); petName.typeText("Pera")
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 5))
        app.buttons["personal.addCare"].tap()
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.staticTexts["Tarama"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Takip"].tap()
        app.buttons["supply.add"].tap()
        let product = app.textFields["supply.name"]
        product.tap(); product.typeText("Kuru mama")
        let stock = app.textFields["supply.amount"]
        stock.tap(); stock.typeText("2")
        let threshold = app.textFields["supply.threshold"]
        threshold.tap(); threshold.typeText("0,5")
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.staticTexts["Kuru mama"].waitForExistence(timeout: 5))
        app.staticTexts["Kuru mama"].firstMatch.tap()
        app.buttons["supply.record"].tap()
        let amount = app.textFields["supply.entryAmount"]
        amount.tap(); amount.typeText("1,75")
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.staticTexts["0,25 kg kaldı"].waitForExistence(timeout: 5))
        capture("03 Mama miktarı ve geçmiş", app: app)
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Pera"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Kuru mama"].exists)
        XCTAssertTrue(app.staticTexts["Tarama"].exists)
        capture("02 Kişisel günlük", app: app)
        app.tabBars.buttons["Hayvanlarım"].tap()
        capture("04 Hayvanlarım", app: app)
        app.tabBars.buttons["Profil"].tap()
        app.buttons["workspace.switch"].tap()
        waitUntilHittable(app.buttons["workspace.business"])
        app.buttons["workspace.business"].tap()
        let business = app.textFields["workspace.businessName"]
        XCTAssertTrue(business.waitForExistence(timeout: 5))
        business.tap(); business.typeText("Deneme Atölyesi")
        app.buttons["workspace.startBusiness"].tap()
        XCTAssertTrue(app.tabBars.buttons["Müşteriler"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Müşteriler"].tap()
        XCTAssertFalse(app.staticTexts["Pera"].exists)
        XCTAssertFalse(app.staticTexts["Elif Yılmaz"].exists)
        app.tabBars.buttons["Ayarlar"].tap()
        app.buttons["workspace.switch"].tap()
        waitUntilHittable(app.buttons["workspace.personal"])
        app.buttons["workspace.personal"].tap()
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Pera"].firstMatch.exists)
    }

    private func capture(_ name: String, app: XCUIApplication) {
        // Wait for matching rendered frames so tab-transition fades are not delivered as designs.
        var screenshot = app.screenshot()
        for _ in 0..<6 {
            let next = app.screenshot()
            if next.pngRepresentation == screenshot.pngRepresentation { screenshot = next; break }
            screenshot = next
        }
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitUntilHittable(_ element: XCUIElement) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 8), .completed)
    }
}
