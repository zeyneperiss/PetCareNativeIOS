import Foundation
import Observation
import FirebaseCore
import FirebaseAuth
import UIKit

@MainActor
final class FirebaseAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseConnection.configure()
        return true
    }
}

@MainActor
enum FirebaseConnection {
    static private(set) var configurationError: String?
    static var auth: Auth? {
        let app = AccountRuntime.usesEmulator ? FirebaseApp.app(name: "PetCareAuthUITests") : FirebaseApp.app()
        return app.map { Auth.auth(app: $0) }
    }

    static func configure() {
        guard !AccountRuntime.bypassesAuthentication else { return }
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let options = FirebaseOptions(contentsOfFile: path), options.bundleID == Bundle.main.bundleIdentifier else {
            configurationError = "Hesap bağlantısının uygulama ayarları bulunamadı."
            return
        }
        if AccountRuntime.usesEmulator {
            // A named app and a demo project keep test credentials out of the production Keychain namespace.
            options.projectID = AccountRuntime.emulatorProject
            options.apiKey = "fake-api-key"
            FirebaseApp.configure(name: "PetCareAuthUITests", options: options)
            auth?.useEmulator(withHost: "127.0.0.1", port: 9099)
            if ProcessInfo.processInfo.arguments.contains("--reset-auth-test-session") { try? auth?.signOut() }
        } else {
            FirebaseApp.configure(options: options)
        }
        auth?.languageCode = "tr"
    }
}

struct AccountIdentity: Equatable {
    let uid: String
    let email: String
    let isVerified: Bool
    init(_ user: User) {
        uid = user.uid
        email = user.email ?? ""
        isVerified = user.isEmailVerified
    }
}

@MainActor
@Observable
final class AccountSession {
    private(set) var identity: AccountIdentity?
    private(set) var isReady = false
    private(set) var isBusy = false
    private(set) var configurationError: String?
    var requestsAuthentication = false
    var verificationMessage: String?
    var accountNotice: String?
    @ObservationIgnored private var listener: AuthStateDidChangeListenerHandle?

    func start() {
        guard !isReady, listener == nil else { return }
        if AccountRuntime.bypassesAuthentication { isReady = true; return }
        guard let auth = FirebaseConnection.auth else {
            configurationError = FirebaseConnection.configurationError ?? "Hesap bağlantısı açılamadı."
            isReady = true
            return
        }
        listener = auth.addStateDidChangeListener { [weak self] _, _ in
            Task { @MainActor [weak self] in
                // Read the current SDK user, rather than applying an older queued callback.
                self?.refreshIdentity()
                self?.isReady = true
            }
        }
    }

    func signIn(_ input: AccountInput) async throws {
        if let message = input.validationMessage(for: .login) { throw InputError(message: message) }
        try begin()
        defer { isBusy = false }
        _ = try await requireAuth().signIn(withEmail: input.cleanEmail, password: input.password)
        refreshIdentity()
    }

    func register(_ input: AccountInput) async throws {
        if let message = input.validationMessage(for: .register) { throw InputError(message: message) }
        try begin()
        defer { isBusy = false }
        let result = try await requireAuth().createUser(withEmail: input.cleanEmail, password: input.password)
        refreshIdentity()
        do {
            try await result.user.sendEmailVerification()
            verificationMessage = "Doğrulama bağlantısı e-posta adresinize gönderildi. Gelen kutusu ve istenmeyen klasörünü kontrol edin."
        } catch {
            verificationMessage = "Hesabınız oluşturuldu. Doğrulama e-postası gönderilemedi; aşağıdan yeniden deneyebilirsiniz."
        }
    }

    func sendVerification() async throws {
        try begin()
        defer { isBusy = false }
        guard let user = try requireAuth().currentUser else { throw InputError(message: "Yeniden giriş yapın.") }
        try await user.sendEmailVerification()
        verificationMessage = "Yeni doğrulama bağlantısı gönderildi. Gelen kutusu ve istenmeyen klasörünü kontrol edin."
    }

    func reloadVerification() async throws {
        try begin()
        defer { isBusy = false }
        try await requireAuth().currentUser?.reload()
        refreshIdentity()
        if identity?.isVerified == false { verificationMessage = "Önce e-postadaki doğrulama bağlantısını açın, ardından yeniden kontrol edin." }
    }

    func sendPasswordReset(email: String) async throws {
        guard AccountInput(email: email).validEmail else { throw InputError(message: "Geçerli bir e-posta adresi yazın.") }
        try begin()
        defer { isBusy = false }
        do { try await requireAuth().sendPasswordReset(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines)) }
        catch {
            // Do not disclose whether a particular email address has an account.
            if AuthErrorCode(rawValue: (error as NSError).code) != .userNotFound { throw error }
        }
    }

    func signOut() throws {
        guard !isBusy else { return }
        try requireAuth().signOut()
        verificationMessage = nil
        requestsAuthentication = true
        refreshIdentity()
    }

    func deleteEmailAccount(password: String) async throws {
        try begin()
        defer { isBusy = false }
        let auth = try requireAuth()
        guard let user = auth.currentUser, let email = user.email else { throw InputError(message: "Yeniden giriş yapın.") }
        let uid = user.uid
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        _ = try await user.reauthenticate(with: credential)
        guard auth.currentUser?.uid == uid else { throw InputError(message: "Hesap değişti. Yeniden giriş yapın.") }
        try await user.delete()
        requestsAuthentication = true
        refreshIdentity()
    }

    private func begin() throws {
        guard !isBusy else { throw InputError(message: "Önceki işlem henüz tamamlanmadı.") }
        isBusy = true
        accountNotice = nil
    }
    private func requireAuth() throws -> Auth {
        guard let auth = FirebaseConnection.auth else { throw InputError(message: "Hesap bağlantısı hazır değil.") }
        return auth
    }
    private func refreshIdentity() {
        let current = FirebaseConnection.auth?.currentUser.map(AccountIdentity.init)
        if current?.uid != identity?.uid { verificationMessage = nil }
        identity = current
    }

    static func message(for error: Error) -> String {
        if let input = error as? InputError { return input.message }
        switch AuthErrorCode(rawValue: (error as NSError).code) {
        case .invalidEmail: return "Geçerli bir e-posta adresi yazın."
        case .wrongPassword, .invalidCredential, .userNotFound: return "E-posta veya şifre doğrulanamadı. Bilgilerinizi kontrol edin."
        case .emailAlreadyInUse: return "Bu e-postayla bir hesap oluşturulamıyor. Giriş yapmayı veya şifre sıfırlamayı deneyin."
        case .weakPassword: return "Daha güçlü bir şifre seçin."
        case .networkError: return "Bağlantı kurulamadı. İnternet bağlantınızı kontrol edip yeniden deneyin."
        case .tooManyRequests: return "Çok fazla deneme yapıldı. Biraz bekleyip yeniden deneyin."
        case .requiresRecentLogin: return "Bu işlem için çıkış yapıp yeniden giriş yapın."
        case .userDisabled, .userTokenExpired, .invalidUserToken: return "Oturum doğrulanamadı. Yeniden giriş yapın."
        default: return "İşlem tamamlanamadı. Lütfen yeniden deneyin."
        }
    }
}
