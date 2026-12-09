import SwiftUI
import SwiftData

@main
@MainActor
struct PetCareApp: App {
    @UIApplicationDelegateAdaptor(FirebaseAppDelegate.self) private var appDelegate
    @State private var accountSession = AccountSession()
    private let startup: Result<ModelContainer, Error>

    init() {
        AppAppearance.configure()
        startup = Result { try DataBootstrap.makeContainer() }
    }

    var body: some Scene {
        WindowGroup {
            switch startup {
            case .success(let container):
                AccountGate(previewContainer: container).environment(accountSession)
            case .failure:
                ContentUnavailableView("Kayıtlar açılamadı", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text("Verilerinize şu anda ulaşılamıyor. Lütfen uygulamayı yeniden açın."))
            }
        }
    }
}

enum AppTab: Hashable {
    case daily, customers, settings
}

struct AppRoot: View {
    @AppStorage("workspace") private var workspace = ""
    @Query(sort: \PersonalProfile.createdAt) private var personalProfiles: [PersonalProfile]
    @State private var tab: AppTab = .daily
    var body: some View {
        Group {
            if workspace == WorkspaceMode.personal.rawValue, let owner = personalProfiles.first {
                PersonalRoot(owner: owner)
            } else if workspace == WorkspaceMode.business.rawValue {
                businessTabs
            } else {
                WorkspaceChoiceView()
            }
        }
        .tint(Palette.green).font(Typography.body).foregroundStyle(Palette.ink)
    }

    private var businessTabs: some View {
        TabView(selection: $tab) {
            NavigationStack { DailyView() }
                .tabItem { Label { Text("Günlük") } icon: { Image("TabDaily") } }.tag(AppTab.daily)
            NavigationStack { CustomersView() }
                .tabItem { Label { Text("Müşteriler") } icon: { Image("TabCustomers") } }.tag(AppTab.customers)
            NavigationStack { SettingsView() }
                .tabItem { Label { Text("Ayarlar") } icon: { Image("TabSettings") } }.tag(AppTab.settings)
        }
        .tint(Palette.green)
        .font(Typography.body)
        .foregroundStyle(Palette.ink)
    }
}
