import XCTest
import Foundation

final class AccountUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func testFirebaseEmailLifecycleAndAccountIsolation() async throws {
        let app = XCUIApplication()
        let suffix = UUID().uuidString.lowercased()
        let firstEmail = "owner-a-\(suffix)@example.test"
        let secondEmail = "owner-b-\(suffix)@example.test"
        let password = "PetCare-Test-2026!"
        let newPassword = "PetCare-Reset-2026!"
        app.launchArguments = ["--ui-testing", "--auth-emulator", "--reset-test-store", "--reset-auth-test-session"]
        app.launch()
        XCTAssertTrue(app.textFields["auth.email"].waitForExistence(timeout: 20))
        capture("01 Firebase giriş", app)
        try await register(firstEmail, password: password, app: app)
        app.buttons["workspace.personal"].tap()
        XCTAssertTrue(app.buttons["personal.firstPet"].waitForExistence(timeout: 8))
        app.buttons["personal.firstPet"].tap()
        let name = app.textFields["personal.petName"]
        name.tap(); name.typeText("Atlas")
        app.buttons["form.save"].tap()
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 8))
        app.tabBars.buttons["Profil"].tap()
        app.buttons["auth.signOut"].tap()
        XCTAssertTrue(app.textFields["auth.email"].waitForExistence(timeout: 8))

        try await register(secondEmail, password: password, app: app)
        app.buttons["workspace.personal"].tap()
        XCTAssertTrue(app.buttons["personal.firstPet"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["Atlas"].exists)
        app.tabBars.buttons["Profil"].tap()
        app.buttons["auth.signOut"].tap()

        login(firstEmail, password: password, app: app)
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["Atlas"].firstMatch.exists)
        app.terminate()
        app.launchArguments = ["--ui-testing", "--auth-emulator"]
        app.launch()
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Atlas"].firstMatch.exists)
        app.tabBars.buttons["Profil"].tap()
        capture("03 Hesap profili", app)
        app.buttons["auth.changePassword"].tap()
        XCTAssertTrue(app.buttons["auth.sendReset"].waitForExistence(timeout: 8))
        app.buttons["auth.sendReset"].tap()
        XCTAssertTrue(app.staticTexts["auth.resetSent"].waitForExistence(timeout: 10))
        try await applyCode(email: firstEmail, kind: "PASSWORD_RESET", newPassword: newPassword)
        app.buttons["Kapat"].tap()
        app.buttons["auth.signOut"].tap()
        login(firstEmail, password: password, app: app)
        XCTAssertTrue(app.staticTexts["auth.error"].waitForExistence(timeout: 10))
        app.terminate(); app.launch()
        login(firstEmail, password: newPassword, app: app)
        XCTAssertTrue(app.buttons["personal.addCare"].waitForExistence(timeout: 12))
        app.tabBars.buttons["Profil"].tap()
        app.buttons["auth.delete"].tap()
        let deletePassword = app.secureTextFields["auth.deletePassword"]
        XCTAssertTrue(deletePassword.waitForExistence(timeout: 8))
        deletePassword.tap(); deletePassword.typeText(newPassword)
        app.buttons["auth.confirmDelete"].tap()
        app.buttons["auth.finalDelete"].tap()
        XCTAssertTrue(app.textFields["auth.email"].waitForExistence(timeout: 15))
        login(firstEmail, password: newPassword, app: app)
        XCTAssertTrue(app.staticTexts["auth.error"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func register(_ email: String, password: String, app: XCUIApplication) async throws {
        XCTAssertTrue(app.segmentedControls["auth.mode"].waitForExistence(timeout: 10))
        app.segmentedControls["auth.mode"].buttons["Hesap oluştur"].tap()
        XCTAssertFalse(app.buttons["auth.submit"].isEnabled)
        let emailField = app.textFields["auth.email"]
        emailField.tap(); emailField.typeText(email)
        let passwordField = app.secureTextFields["auth.password"]
        passwordField.tap(); passwordField.typeText(password)
        let confirm = app.secureTextFields["auth.confirmation"]
        confirm.tap(); confirm.typeText(password)
        app.buttons["auth.submit"].tap()
        XCTAssertTrue(app.staticTexts["auth.verifyTitle"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["workspace.personal"].exists)
        capture("02 E-posta doğrulama", app)
        try await applyCode(email: email, kind: "VERIFY_EMAIL")
        app.buttons["auth.checkVerification"].tap()
        XCTAssertTrue(app.buttons["workspace.personal"].waitForExistence(timeout: 12))
    }

    @MainActor
    private func login(_ email: String, password: String, app: XCUIApplication) {
        XCTAssertTrue(app.textFields["auth.email"].waitForExistence(timeout: 10))
        let emailField = app.textFields["auth.email"]
        emailField.tap(); emailField.typeText(email)
        let passwordField = app.secureTextFields["auth.password"]
        passwordField.tap(); passwordField.typeText(password)
        app.buttons["auth.submit"].tap()
    }

    private struct Codes: Decodable { let oobCodes: [Code]? }
    private struct Code: Decodable { let email: String; let requestType: String; let oobLink: String }

    private func applyCode(email: String, kind: String, newPassword: String? = nil) async throws {
        let endpoint = URL(string: "http://127.0.0.1:9099/emulator/v1/projects/demo-petcare/oobCodes")!
        let (data, response) = try await URLSession.shared.data(from: endpoint)
        XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 200)
        let codes = try JSONDecoder().decode(Codes.self, from: data)
        let code = try XCTUnwrap(codes.oobCodes?.last { $0.email == email && $0.requestType == kind })
        var url = try XCTUnwrap(URLComponents(string: code.oobLink))
        // Never follow a code link to the real Firebase project or a non-local recipient.
        XCTAssertEqual(url.host, "127.0.0.1")
        XCTAssertEqual(url.port, 9099)
        guard url.host == "127.0.0.1", url.port == 9099 else { throw URLError(.badURL) }
        if let newPassword { url.queryItems = (url.queryItems ?? []) + [URLQueryItem(name: "newPassword", value: newPassword)] }
        let (_, applied) = try await URLSession.shared.data(from: try XCTUnwrap(url.url))
        XCTAssertEqual((applied as? HTTPURLResponse)?.statusCode, 200)
    }

    @MainActor
    private func capture(_ name: String, _ app: XCUIApplication) {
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
}
