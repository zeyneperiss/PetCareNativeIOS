import SwiftUI
import SwiftData

struct WorkspaceChoiceView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("workspace") private var workspace = ""
    @Query private var businesses: [BusinessProfile]
    @State private var showsBusinessForm = false
    @State private var error: SaveError?
    var isSwitching = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    BrandMark().padding(.top, 20)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Her dostun\nkendine ait bir alanı.").font(Typography.title)
                        Text("PetCare’i nasıl kullanmak istersiniz?")
                            .font(Typography.body).foregroundStyle(Palette.muted)
                    }
                    VStack(spacing: 16) {
                        choice(title: "Evcil hayvanım için", subtitle: "Hayvanlarım, bakım rutinim, mama ve kum takibim.",
                               symbol: "pawprint", identifier: "workspace.personal") {
                            do {
                                _ = try StoreActions.personalProfile(context: context)
                                workspace = WorkspaceMode.personal.rawValue
                                dismiss()
                            } catch { self.error = SaveError(error) }
                        }
                        choice(title: "İşletmem için", subtitle: "Müşterilerim, bakım kayıtlarım ve günlük iş akışım.",
                               symbol: "building.2", identifier: "workspace.business") {
                            if businesses.isEmpty { showsBusinessForm = true }
                            else { workspace = WorkspaceMode.business.rawValue; dismiss() }
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Bir işletmeye bağlı olmanız gerekmez.", systemImage: "checkmark.circle")
                        Text("İki alan arasında daha sonra ayarlardan geçebilirsiniz.")
                            .foregroundStyle(Palette.muted)
                    }.font(Typography.subheadline)
                    Text("Bu önizlemede kayıtlarınız bu iPhone’da tutulur.")
                        .font(Typography.caption).foregroundStyle(Palette.muted)
                }.padding(24)
            }
            .background(Palette.canvas)
            .toolbar {
                if isSwitching { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { dismiss() } } }
            }
            .sheet(isPresented: $showsBusinessForm) { BusinessStartView() }
            .saveErrorAlert($error)
        }
    }

    private func choice(title: String, subtitle: String, symbol: String, identifier: String,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: symbol).font(.system(size: 25, weight: .regular))
                    .foregroundStyle(Palette.green).padding(14).background(Palette.sage, in: RoundedRectangle(cornerRadius: 14))
                HStack {
                    Text(title).font(Typography.detailTitle)
                    Spacer(minLength: 8)
                    Image(systemName: "arrow.up.right").font(Typography.headline)
                }
                Text(subtitle).font(Typography.subheadline).foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.leading)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(22).petCareCard()
        }.buttonStyle(.plain).accessibilityIdentifier(identifier)
    }
}

private struct BusinessStartView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("workspace") private var workspace = ""
    @State private var name = ""
    @State private var error: SaveError?
    var body: some View {
        NavigationStack {
            Form {
                Section("İşletmenizin adı") { TextField("İşletme adı", text: $name).accessibilityIdentifier("workspace.businessName") }
                Section { Text("Müşteri ve bakım kayıtlarınızı bu alanda tutabilirsiniz. Kişisel hayvanlarınız ayrı alanda kalır.") }
            }
            .navigationTitle("İşletme alanı").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Başla") {
                        context.insert(BusinessProfile(name: name.trimmingCharacters(in: .whitespacesAndNewlines)))
                        do {
                            try StoreActions.save(context)
                            workspace = WorkspaceMode.business.rawValue
                            dismiss()
                        } catch { self.error = SaveError(error) }
                    }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).accessibilityIdentifier("workspace.startBusiness")
                }
            }.saveErrorAlert($error)
        }.tint(Palette.green)
    }
}

struct WorkspaceSettingsSection: View {
    @State private var showsChoice = false
    var body: some View {
        Section("Kullanım alanı") {
            Button { showsChoice = true } label: { Label("Kişisel / işletme alanını değiştir", systemImage: "arrow.left.arrow.right") }
                .accessibilityIdentifier("workspace.switch")
                .fullScreenCover(isPresented: $showsChoice) { WorkspaceChoiceView(isSwitching: true) }
        }
    }
}
