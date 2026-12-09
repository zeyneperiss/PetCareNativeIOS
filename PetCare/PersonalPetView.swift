import SwiftUI
import SwiftData

private enum PersonalPetSheet: String, Identifiable {
    case edit, care, supply
    var id: String { rawValue }
}

struct PersonalPetDetailView: View {
    let pet: Pet
    let owner: PersonalProfile
    @State private var sheet: PersonalPetSheet?
    private var history: [CareRecord] { pet.careRecords.sorted { $0.performedAt > $1.performedAt } }
    private var reminders: [CareReminder] { pet.reminders.filter { !$0.isCompleted }.sorted { $0.dueDate < $1.dueDate } }
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    PetAvatar(pet: pet, size: 80)
                    Text(pet.name).font(Typography.largeTitle)
                    Text(pet.subtitle).font(Typography.subheadline).foregroundStyle(Palette.muted)
                    if let date = pet.birthDate { LabeledContent("Doğum tarihi", value: date.formatted(.dateTime.day().month(.wide).year())) }
                    if let sex = pet.sex { LabeledContent("Cinsiyet", value: sex) }
                    if let weight = pet.weightKg { LabeledContent("Güncel kilo", value: "\(Quantity.text(weight)) kg") }
                    if !pet.notes.isEmpty { Text(pet.notes).font(Typography.body) }
                }.padding(.vertical, 12)
                Button { sheet = .care } label: { Label("Bakım kaydet", systemImage: "plus.circle") }
                    .accessibilityIdentifier("personal.petCare")
            }
            Section {
                if pet.supplies.isEmpty { Text("Bu hayvan için henüz ürün eklenmedi.").foregroundStyle(Palette.muted) }
                ForEach(pet.supplies.sorted { $0.name < $1.name }) { item in
                    NavigationLink { SupplyDetailView(item: item) } label: { SupplySummaryRow(item: item, isCard: false) }
                }
                Button { sheet = .supply } label: { Label("Mama veya kum ekle", systemImage: "plus") }
            } header: { Text("Mama ve kum") }
            if !reminders.isEmpty {
                Section {
                    ForEach(reminders) { reminder in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(reminder.kind).font(Typography.headline)
                            Text(reminder.dueDate, format: .dateTime.day().month(.wide).year())
                                .font(Typography.subtitle).foregroundStyle(Palette.muted)
                        }.padding(.vertical, 4)
                    }
                } header: { Text("Bakım planı") } footer: { Text("Tarihler uygulama içinde görünür; telefon bildirimi gönderilmez.") }
            }
            Section {
                if history.isEmpty {
                    EmptyCard(title: "İlk bakımını kaydedin", message: "Tarama, tırnak ve diğer bakım kayıtları burada birikir.", symbol: "heart.text.clipboard")
                }
                ForEach(history) { record in CareRow(record: record, showsPet: false) }
            } header: { Text("Bakım geçmişi · \(history.count)") }
        }
        .scrollContentBackground(.hidden).background(Palette.canvas)
        .navigationTitle("Hayvan profili").navigationBarTitleDisplayMode(.inline).detailNavigationChromeVisible()
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Düzenle") { sheet = .edit }.accessibilityIdentifier("personal.editPet") } }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .edit: PersonalPetFormView(owner: owner, pet: pet)
            case .care: CareFormView(pet: pet, owner: owner)
            case .supply: SupplyFormView(owner: owner, pet: pet)
            }
        }
    }
}

struct PersonalPetFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let owner: PersonalProfile
    private let pet: Pet?
    @State private var input: PersonalPetInput
    @State private var error: SaveError?

    init(owner: PersonalProfile, pet: Pet? = nil) {
        self.owner = owner
        self.pet = pet
        // A deliberate editing draft; cancellation never writes to the persisted pet.
        _input = State(initialValue: PersonalPetInput(pet: pet))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Hayvanınız") {
                    TextField("Adı", text: $input.name).textInputAutocapitalization(.words).accessibilityIdentifier("personal.petName")
                    Picker("Tür", selection: $input.species) {
                        ForEach(["Kedi", "Köpek", "Kuş", "Tavşan", "Diğer"], id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Cins (isteğe bağlı)", text: $input.breed)
                    Picker("Cinsiyet", selection: $input.sex) {
                        ForEach(["Belirtilmedi", "Dişi", "Erkek"], id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    Toggle("Doğum tarihini ekle", isOn: $input.hasBirthDate)
                    if input.hasBirthDate { DatePicker("Doğum tarihi", selection: $input.birthDate, in: ...Date.now, displayedComponents: .date) }
                    TextField("Güncel kilo · kg (isteğe bağlı)", text: $input.weight).keyboardType(.decimalPad)
                        .accessibilityIdentifier("personal.petWeight")
                } header: { Text("Diğer bilgiler") } footer: { Text("Bu bilgileri daha sonra da ekleyebilir veya düzenleyebilirsiniz.") }
                Section("Notlar") {
                    TextField("Alışkanlıkları, hassasiyetleri…", text: $input.notes, axis: .vertical).lineLimit(3...7)
                }
                if let message = input.validationMessage, !input.name.isEmpty {
                    Section { Text(message).foregroundStyle(Palette.muted) }
                }
            }
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .navigationTitle(pet == nil ? "Hayvanımı ekle" : "Profili düzenle").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() }.accessibilityIdentifier("form.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        do { try StoreActions.savePersonalPet(input, existing: pet, owner: owner, context: context); dismiss() }
                        catch { self.error = SaveError(error) }
                    }.disabled(input.validationMessage != nil).accessibilityIdentifier("form.save")
                }
            }
            .interactiveDismissDisabled().saveErrorAlert($error)
        }.tint(Palette.green)
    }
}

struct PersonalSettingsView: View {
    @Environment(\.modelContext) private var context
    let owner: PersonalProfile
    @State private var showsName = false
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    BrandMark()
                    Text(owner.name).font(Typography.detailTitle)
                    Text("Hayvanlarınızın size ait alanı.").font(Typography.subheadline).foregroundStyle(Palette.muted)
                }.padding(.vertical, 10)
                Button("Görünen adımı düzenle") { showsName = true }
            }
            WorkspaceSettingsSection()
            AccountSettingsSection()
            Section {
                Label("Bağımsız kullanım", systemImage: "pawprint")
                Text("Bir işletmeye bağlanmadan hayvanlarınızı ve günlük rutinlerini takip edebilirsiniz.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            }
            Section("Hesap ve veriler") {
                Label("Kayıtlar bu iPhone’da", systemImage: "iphone")
                Text("Hesap girişi, bu sürümde kayıtları başka cihazlarla eşitlemez. Hayvan ve bakım kayıtları bu iPhone’da tutulur.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
                Text("Uygulamayı silmek yerel kayıtlarınızı kaybettirebilir. Bulut yedeklemesi henüz bulunmuyor.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            }
            Section("Takip hakkında") {
                Text("Mama ve kum miktarları, sizin girdiğiniz alım ve kullanım kayıtlarıyla değişir. Bakım planı uygulama içinde gösterilir; telefon bildirimi gönderilmez.")
                    .font(Typography.subheadline).foregroundStyle(Palette.muted)
            }
        }
        .navigationTitle("Profil").scrollContentBackground(.hidden).background(Palette.canvas)
        .sheet(isPresented: $showsName) { PersonalNameForm(owner: owner) }
    }
}

private struct PersonalNameForm: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let owner: PersonalProfile
    @State private var name: String
    @State private var error: SaveError?
    init(owner: PersonalProfile) { self.owner = owner; _name = State(initialValue: owner.name) }
    var body: some View {
        NavigationStack {
            Form { TextField("Görünen adınız", text: $name).textInputAutocapitalization(.words) }
                .navigationTitle("Görünen ad").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Kaydet") {
                            owner.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                            do { try StoreActions.save(context); dismiss() } catch { self.error = SaveError(error) }
                        }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }.interactiveDismissDisabled(name != owner.name).saveErrorAlert($error)
        }.tint(Palette.green)
    }
}
