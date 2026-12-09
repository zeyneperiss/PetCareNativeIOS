import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var profiles: [BusinessProfile]
    @State private var showsProfile = false
    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    Image("BrandDog").resizable().scaledToFit().frame(width: 32, height: 32).foregroundStyle(Palette.green)
                        .padding(14).background(Palette.sage, in: Circle()).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(profiles.first?.name ?? "PetCare").font(Typography.section)
                        Text("Bakım çalışma alanınız").font(Typography.subheadline).foregroundStyle(Palette.muted)
                    }
                }.padding(.vertical, 8)
                Button("İşletme adını düzenle") { showsProfile = true }
            } header: { Text("İşletmeniz") }
            WorkspaceSettingsSection()
            AccountSettingsSection()
            Section {
                Label("Kayıtlar bu iPhone’da", systemImage: "iphone")
                Text("İnternetsiz kullanabilirsiniz. Kayıtlar başka telefonlarla paylaşılmaz.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            } header: { Text("Verileriniz") }
            Section {
                Label("Geliştirme sürümü", systemImage: "leaf")
                Text("Önceki önizlemedeki örnek kayıtlar kurgusaldır. Hesap alanınız kendi kayıtlarınızla başlar.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
                Text("Yedekleme ve geri yükleme henüz bu sürüme eklenmedi. Şimdilik yalnızca deneme verisi kullanın.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            } header: { Text("Bu sürüm hakkında") }
            Section {
                LabeledContent("PetCare", value: "0.1")
                Text("Kişisel alana geçerek kendi hayvanlarınızı, mama ve kum miktarlarını takip edebilirsiniz.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            }
        }
        .scrollContentBackground(.hidden).background(Palette.canvas)
        .navigationTitle("Ayarlar")
        .sheet(isPresented: $showsProfile) {
            if let profile = profiles.first { BusinessFormView(profile: profile) }
        }
    }
}

private struct BusinessFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let profile: BusinessProfile
    @State private var name: String
    @State private var error: SaveError?

    init(profile: BusinessProfile) {
        self.profile = profile
        _name = State(initialValue: profile.name)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("İşletme adı") { TextField("İşletmeniz", text: $name).accessibilityIdentifier("business.name") }
            }
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .navigationTitle("İşletme profili").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        do { try StoreActions.save(context); dismiss() } catch { self.error = SaveError(error) }
                    }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .interactiveDismissDisabled(name != profile.name).saveErrorAlert($error)
        }.tint(Palette.green)
    }
}
