import Foundation
import CryptoKit
import SwiftData

enum AccountRuntime {
    static var usesEmulator: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--ui-testing") && ProcessInfo.processInfo.arguments.contains("--auth-emulator")
        #else
        false
        #endif
    }
    static var bypassesAuthentication: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--ui-testing") && !usesEmulator
        #else
        false
        #endif
    }
    static let emulatorProject = "demo-petcare"
}

/// One local database and preference domain per Firebase UID; never reuse the preview store.
@MainActor
enum AccountStore {
    static func key(for uid: String) -> String {
        SHA256.hash(data: Data(uid.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func directory(for uid: String, base: URL = .applicationSupportDirectory,
                          isEmulator: Bool = AccountRuntime.usesEmulator) -> URL {
        base.appending(path: isEmulator ? "PetCareAuthUITestAccounts" : "PetCareAccounts", directoryHint: .isDirectory)
            .appending(path: key(for: uid), directoryHint: .isDirectory)
    }

    static func preferenceSuite(for uid: String, isEmulator: Bool = AccountRuntime.usesEmulator) -> String {
        "com.petcare.nativeexample.\(isEmulator ? "auth-tests" : "account").\(key(for: uid))"
    }

    static func makeContainer(uid: String, base: URL = .applicationSupportDirectory,
                              isEmulator: Bool = AccountRuntime.usesEmulator) throws -> ModelContainer {
        guard !uid.isEmpty else { throw InputError(message: "Hesap kimliği bulunamadı.") }
        let directory = directory(for: uid, base: base, isEmulator: isEmulator)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let config = ModelConfiguration("Account", schema: DataBootstrap.schema,
                                        url: directory.appending(path: "account.store"), cloudKitDatabase: .none)
        let container = try ModelContainer(for: DataBootstrap.schema, configurations: [config])
        container.mainContext.autosaveEnabled = false
        return container
    }

    static func preferences(uid: String, isEmulator: Bool = AccountRuntime.usesEmulator) -> UserDefaults {
        UserDefaults(suiteName: preferenceSuite(for: uid, isEmulator: isEmulator))!
    }

    static func erasePreferences(uid: String) {
        let suite = preferenceSuite(for: uid)
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
    }

    static func eraseRecords(in container: ModelContainer) throws {
        if #available(iOS 18, *) { try container.erase() }
        else { container.deleteAllData() }
    }
}

enum AccountFormMode: String, CaseIterable { case login = "Giriş yap", register = "Hesap oluştur" }

struct AccountInput {
    var email = ""
    var password = ""
    var confirmation = ""
    var cleanEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    var validEmail: Bool { cleanEmail.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil }
    func validationMessage(for mode: AccountFormMode) -> String? {
        guard validEmail else { return "Geçerli bir e-posta adresi yazın." }
        guard !password.isEmpty else { return "Şifrenizi yazın." }
        if mode == .register {
            guard password.count >= 8 else { return "En az 8 karakterli bir şifre seçin." }
            guard password == confirmation else { return "Şifreler birbiriyle eşleşmiyor." }
        }
        return nil
    }
}
