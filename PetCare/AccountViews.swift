import SwiftUI
import SwiftData

struct AccountGate: View {
    let previewContainer: ModelContainer
    @Environment(AccountSession.self) private var session
    @AppStorage("prefersPreview", store: AppPreferences.defaults) private var prefersPreview = false

    var body: some View {
        Group {
            if AccountRuntime.bypassesAuthentication {
                preview
            } else if !session.isReady {
                ProgressView("Hesabınız açılıyor…")
            } else if let identity = session.identity {
                if identity.isVerified { AccountWorkspaceHost(uid: identity.uid).id(identity.uid) }
                else { EmailVerificationView(email: identity.email) }
            } else if prefersPreview && !session.requestsAuthentication {
                preview
            } else {
                AccountWelcomeView()
            }
        }
        .font(Typography.body).foregroundStyle(Palette.ink).tint(Palette.green)
        .environment(\.locale, Locale(identifier: "tr_TR"))
        .task { session.start() }
        .onChange(of: session.identity?.uid) {
            if session.identity != nil { prefersPreview = false; session.requestsAuthentication = false }
        }
    }

    private var preview: some View {
        AppRoot().modelContainer(previewContainer).defaultAppStorage(AppPreferences.defaults).id("preview")
    }
}

private struct AccountWorkspace {
    let container: ModelContainer
    let preferences: UserDefaults
}

private struct AccountWorkspaceHost: View {
    @Environment(AccountSession.self) private var session
    let uid: String
    @State private var workspace: AccountWorkspace?
    @State private var error: SaveError?
    var body: some View {
        Group {
            if let workspace {
                AppRoot().modelContainer(workspace.container).defaultAppStorage(workspace.preferences)
            } else if error != nil {
                VStack(spacing: 20) {
                    ContentUnavailableView("Kayıtlar açılamadı", systemImage: "externaldrive.badge.exclamationmark",
                                           description: Text("Hesabınıza ait yerel kayıtlar açılamadı. Yeniden deneyebilirsiniz."))
                    Button("Yeniden dene") { load() }
                    Button("Çıkış yap") { do { try session.signOut() } catch { self.error = SaveError(error) } }
                }.padding(24)
            } else { ProgressView("Kayıtlarınız açılıyor…") }
        }.task { load() }
    }
    private func load() {
        do {
            let container = try AccountStore.makeContainer(uid: uid)
            workspace = AccountWorkspace(container: container, preferences: AccountStore.preferences(uid: uid))
            error = nil
        } catch { self.error = SaveError(error) }
    }
}

struct AccountWelcomeView: View {
    @Environment(AccountSession.self) private var session
    @AppStorage("prefersPreview", store: AppPreferences.defaults) private var prefersPreview = false
    @State private var mode: AccountFormMode = .login
    @State private var input = AccountInput()
    @State private var errorMessage: String?
    @State private var showsReset = false
    @FocusState private var focused: Field?
    private enum Field: Hashable { case email, password, confirmation }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    BrandMark().padding(.top, 20)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Her gün, onun için.").font(Typography.title)
                        Text("Hayvanlarınızın bakımını kendi alanınızdan takip edin.")
                            .font(Typography.body).foregroundStyle(Palette.muted)
                    }
                    Picker("Hesap işlemi", selection: $mode) {
                        ForEach(AccountFormMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented).accessibilityIdentifier("auth.mode")
                    VStack(alignment: .leading, spacing: 16) {
                        labeledField("E-posta") {
                            TextField("E-posta adresiniz", text: $input.email)
                                .keyboardType(.emailAddress).textContentType(.emailAddress)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .focused($focused, equals: .email).submitLabel(.next)
                                .onSubmit { focused = .password }.accessibilityIdentifier("auth.email")
                        }
                        labeledField("Şifre") {
                            SecureField(mode == .register ? "En az 8 karakter" : "Şifreniz", text: $input.password)
                                .textContentType(mode == .register ? .newPassword : .password)
                                .focused($focused, equals: .password).submitLabel(mode == .register ? .next : .go)
                                .onSubmit { if mode == .register { focused = .confirmation } else { submit() } }
                                .accessibilityIdentifier("auth.password")
                        }
                        if mode == .register {
                            labeledField("Şifre tekrar") {
                                SecureField("Şifrenizi yeniden yazın", text: $input.confirmation).textContentType(.newPassword)
                                    .focused($focused, equals: .confirmation).submitLabel(.go).onSubmit { submit() }
                                    .accessibilityIdentifier("auth.confirmation")
                            }
                        }
                    }
                    if let message = errorMessage ?? session.configurationError ?? session.accountNotice {
                        Text(message).font(Typography.subheadline).foregroundStyle(Palette.ink)
                            .accessibilityIdentifier("auth.error")
                    }
                    Button { submit() } label: {
                        HStack { if session.isBusy { ProgressView().tint(.white) }; Text(mode.rawValue) }
                    }
                    .buttonStyle(PetCarePrimaryButtonStyle())
                    .disabled(input.validationMessage(for: mode) != nil || session.isBusy || session.configurationError != nil)
                    .accessibilityIdentifier("auth.submit")
                    if mode == .login {
                        Button("Şifremi unuttum") { focused = nil; showsReset = true }
                            .font(Typography.subheadline).disabled(session.isBusy).accessibilityIdentifier("auth.forgot")
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Bir işletmeye bağlı olmanız gerekmez.", systemImage: "pawprint")
                        Text("Bu sürümde hayvan ve bakım kayıtları bu iPhone’da tutulur; başka cihazlarla eşitlenmez.")
                            .foregroundStyle(Palette.muted)
                    }.font(Typography.subheadline)
                    Button("Üye olmadan dene") {
                        input.password = ""; input.confirmation = ""
                        session.requestsAuthentication = false
                        prefersPreview = true
                    }.font(Typography.headline).disabled(session.isBusy).accessibilityIdentifier("auth.preview")
                    Text("Önizleme kayıtları hesabınıza otomatik aktarılmaz. Apple ile giriş, Apple Developer kurulumu tamamlandığında açılacak.")
                        .font(Typography.caption).foregroundStyle(Palette.muted)
                }.frame(maxWidth: 540).padding(24).frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively).background(Palette.canvas)
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Bitti") { focused = nil } } }
            .sheet(isPresented: $showsReset) { PasswordResetView(email: input.cleanEmail) }
            .onChange(of: mode) { errorMessage = nil; input.password = ""; input.confirmation = "" }
            .onDisappear { input.password = ""; input.confirmation = "" }
        }
    }

    private func labeledField<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(Typography.subheadline).foregroundStyle(Palette.muted)
            content().padding(15).background(Palette.field, in: RoundedRectangle(cornerRadius: 12))
        }
    }
    private func submit() {
        guard input.validationMessage(for: mode) == nil, !session.isBusy, session.configurationError == nil else { return }
        focused = nil
        errorMessage = nil
        let draft = input
        let requestedMode = mode
        Task {
            do {
                if requestedMode == .login { try await session.signIn(draft) }
                else { try await session.register(draft) }
                input.password = ""; input.confirmation = ""
            } catch { errorMessage = AccountSession.message(for: error) }
        }
    }
}

private struct EmailVerificationView: View {
    @Environment(AccountSession.self) private var session
    let email: String
    @State private var errorMessage: String?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                BrandMark().padding(.top, 20)
                Image(systemName: "envelope.open").font(.system(size: 36)).foregroundStyle(Palette.green).accessibilityHidden(true)
                Text("E-postanızı doğrulayın").font(Typography.title).accessibilityIdentifier("auth.verifyTitle")
                Text(email).font(Typography.headline).textSelection(.enabled)
                Text("E-postadaki bağlantıyı açın, ardından buraya dönüp devam edin.")
                    .font(Typography.body).foregroundStyle(Palette.muted)
                if let message = errorMessage ?? session.verificationMessage { Text(message).font(Typography.subheadline) }
                Button {
                    perform { try await session.reloadVerification() }
                } label: { Text(session.isBusy ? "Kontrol ediliyor…" : "E-postamı doğruladım") }
                    .buttonStyle(PetCarePrimaryButtonStyle()).disabled(session.isBusy).accessibilityIdentifier("auth.checkVerification")
                Button("Doğrulama e-postasını yeniden gönder") { perform { try await session.sendVerification() } }
                    .font(Typography.subheadline).disabled(session.isBusy).accessibilityIdentifier("auth.resend")
                Button("Başka hesapla giriş yap") {
                    do { try session.signOut() } catch { errorMessage = AccountSession.message(for: error) }
                }.disabled(session.isBusy)
            }.frame(maxWidth: 540).padding(24).frame(maxWidth: .infinity)
        }.background(Palette.canvas)
    }
    private func perform(_ action: @escaping () async throws -> Void) {
        errorMessage = nil
        Task { do { try await action() } catch { errorMessage = AccountSession.message(for: error) } }
    }
}

struct PasswordResetView: View {
    @Environment(AccountSession.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var input = AccountInput()
    @State private var sent = false
    @State private var errorMessage: String?
    init(email: String = "") { _input = State(initialValue: AccountInput(email: email)) }
    var body: some View {
        NavigationStack {
            Form {
                if sent {
                    Section { Label("Gelen kutunuzu kontrol edin", systemImage: "envelope")
                        Text("Bu e-postayla bir hesap varsa şifre yenileme bağlantısı gönderildi.")
                            .accessibilityIdentifier("auth.resetSent") }
                } else {
                    Section {
                        TextField("E-posta adresiniz", text: $input.email).keyboardType(.emailAddress).textContentType(.emailAddress)
                            .textInputAutocapitalization(.never).autocorrectionDisabled().accessibilityIdentifier("auth.resetEmail")
                        Button(session.isBusy ? "Gönderiliyor…" : "Yenileme bağlantısı gönder") {
                            errorMessage = nil
                            Task {
                                do { try await session.sendPasswordReset(email: input.cleanEmail); sent = true }
                                catch { errorMessage = AccountSession.message(for: error) }
                            }
                        }.disabled(!input.validEmail || session.isBusy).accessibilityIdentifier("auth.sendReset")
                    } footer: { Text("Hesabınızın e-posta adresini yazın.") }
                }
                if let errorMessage { Section { Text(errorMessage) } }
            }
            .navigationTitle("Şifre yenile").navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() }.disabled(session.isBusy) } }
            .interactiveDismissDisabled(session.isBusy)
        }.tint(Palette.green)
    }
}

private enum AccountSheet: String, Identifiable {
    case password, delete
    var id: String { rawValue }
}

struct AccountSettingsSection: View {
    @Environment(AccountSession.self) private var session
    @State private var sheet: AccountSheet?
    @State private var errorMessage: String?
    var body: some View {
        Section("Hesabım") {
            if let identity = session.identity {
                Label(identity.email, systemImage: "person.crop.circle").font(Typography.subheadline).textSelection(.enabled)
                Button("Şifremi yenile") { sheet = .password }.accessibilityIdentifier("auth.changePassword")
                Button("Çıkış yap") {
                    do { try session.signOut() } catch { errorMessage = AccountSession.message(for: error) }
                }.disabled(session.isBusy).accessibilityIdentifier("auth.signOut")
                Button("Hesabımı sil", role: .destructive) { sheet = .delete }.accessibilityIdentifier("auth.delete")
            } else {
                Label("Önizleme kullanıyorsunuz", systemImage: "iphone")
                Button("Hesap oluştur / giriş yap") { session.requestsAuthentication = true }.accessibilityIdentifier("auth.open")
                Text("Önizleme kayıtları bu iPhone’da ayrı kalır; bir hesaba otomatik aktarılmaz.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            }
            if let errorMessage { Text(errorMessage).font(Typography.subheadline) }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .password: PasswordResetView(email: session.identity?.email ?? "")
            case .delete: DeleteAccountView()
            }
        }
    }
}

private struct DeleteAccountView: View {
    @Environment(AccountSession.self) private var session
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var confirmsDelete = false
    @State private var errorMessage: String?
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Hesabınız ve bu iPhone’daki bu hesaba ait hayvan, bakım ve takip kayıtları kalıcı olarak silinir. Diğer hesapların ve önizlemenin kayıtları korunur.")
                    SecureField("İşlemi doğrulamak için şifreniz", text: $password).textContentType(.password)
                        .accessibilityIdentifier("auth.deletePassword")
                    Button("Hesabımı ve kayıtlarımı sil", role: .destructive) { confirmsDelete = true }
                        .disabled(password.isEmpty || session.isBusy).accessibilityIdentifier("auth.confirmDelete")
                }
                if let errorMessage { Section { Text(errorMessage) } }
            }
            .navigationTitle("Hesabı sil").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("İptal") { password = ""; dismiss() }.disabled(session.isBusy) } }
            .confirmationDialog("Hesabınız ve kayıtlarınız silinsin mi?", isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button("Kalıcı olarak sil", role: .destructive) { delete() }.accessibilityIdentifier("auth.finalDelete")
                Button("Vazgeç", role: .cancel) {}
            }.interactiveDismissDisabled(session.isBusy)
        }.tint(Palette.green)
    }
    private func delete() {
        guard let uid = session.identity?.uid else { return }
        let container = context.container
        Task {
            var deletedOnServer = false
            do {
                try await session.deleteEmailAccount(password: password)
                deletedOnServer = true
                password = ""
                try AccountStore.eraseRecords(in: container)
                AccountStore.erasePreferences(uid: uid)
                session.accountNotice = "Hesabınız ve bu iPhone’daki bu hesaba ait kayıtlar silindi."
            } catch {
                if deletedOnServer { session.accountNotice = "Hesabınız silindi. Bu iPhone’daki yerel kayıtlar temizlenemedi; uygulamayı yeniden açın." }
                else { errorMessage = AccountSession.message(for: error) }
            }
        }
    }
}
