import SwiftUI
import SwiftData

struct PetDetailView: View {
    let pet: Pet
    @State private var showsCareForm = false

    private var history: [CareRecord] { pet.careRecords.sorted { $0.performedAt > $1.performedAt } }
    private var reminders: [CareReminder] {
        pet.reminders.filter { !$0.isCompleted }.sorted { $0.dueDate < $1.dueDate }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    PetAvatar(pet: pet, size: 80)
                    Text(pet.name).font(Typography.largeTitle).textSelection(.enabled)
                    Text(pet.subtitle).font(Typography.subheadline).foregroundStyle(Palette.muted)
                    if let customer = pet.customer {
                        Label(customer.name, systemImage: "person").font(Typography.subheadline).foregroundStyle(Palette.green)
                    }
                    if !pet.notes.isEmpty { Text(pet.notes).font(Typography.body) }
                }.padding(.vertical, 12)
                if pet.isVisible {
                    Button { showsCareForm = true } label: { Label("Bakım kaydet", systemImage: "plus.circle.fill") }
                        .font(Typography.headline).padding(.vertical, 4).accessibilityIdentifier("pet.addCare")
                } else {
                    Label("Müşteri arşivde; geçmiş korunuyor.", systemImage: "archivebox")
                        .font(Typography.subheadline).foregroundStyle(Palette.muted)
                }
            }
            if !reminders.isEmpty {
                Section {
                    ForEach(reminders) { reminder in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(reminder.kind).font(Typography.headline)
                            Text(reminder.dueDate, format: .dateTime.day().month(.wide).year())
                                .font(Typography.subheadline).foregroundStyle(Palette.green)
                        }.padding(.vertical, 5)
                    }
                } header: { Text("Bakım hatırlatmaları") } footer: { Text("Bunlar bakım önerileridir; kesinleşmiş randevu değildir.") }
            }
            Section {
                if history.isEmpty {
                    EmptyCard(title: "Birlikte başlayalım", message: "Bu dostumuzun tamamlanan bakımları burada birikecek.", symbol: "heart.text.clipboard")
                } else {
                    ForEach(history) { record in CareRow(record: record, showsPet: false) }
                }
            } header: { Text("Bakım geçmişi · \(history.count)") }
        }
        .scrollContentBackground(.hidden).background(Palette.canvas)
        .navigationTitle("Hayvan profili").navigationBarTitleDisplayMode(.inline).detailNavigationChromeVisible()
        .sheet(isPresented: $showsCareForm) { CareFormView(pet: pet) }
    }
}

struct PetFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let customer: Customer
    @State private var name = ""
    @State private var species = "Köpek"
    @State private var breed = ""
    @State private var notes = ""
    @State private var error: SaveError?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Hayvanın adı", text: $name)
                        .textInputAutocapitalization(.words).focused($focused).accessibilityIdentifier("pet.name")
                    Picker("Tür", selection: $species) {
                        ForEach(["Köpek", "Kedi", "Diğer"], id: \.self) { Text($0).tag($0) }
                    }
                    TextField("Cins (isteğe bağlı)", text: $breed).accessibilityIdentifier("pet.breed")
                } header: { Text("Dostumuzu tanıyalım") } footer: { Text("\(customer.name) adlı müşteriye eklenecek.") }
                Section("Bakım notu") {
                    TextField("Bakım sırasında bilinmesi gerekenler", text: $notes, axis: .vertical)
                        .lineLimit(3...8).accessibilityIdentifier("pet.notes")
                }
            }
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .navigationTitle("Yeni hayvan").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() }.accessibilityIdentifier("form.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("form.save")
                }
            }
            .interactiveDismissDisabled(!name.isEmpty || !breed.isEmpty || !notes.isEmpty)
            .saveErrorAlert($error)
        }.tint(Palette.green)
    }

    private func save() {
        do {
            try StoreActions.addPet(name: name, species: species, breed: breed, notes: notes, customer: customer, context: context)
            dismiss()
        } catch { self.error = SaveError(error) }
    }
}

struct CareFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Pet.name) private var pets: [Pet]
    private let fixedPet: Pet?
    private let ownerID: UUID?
    @State private var petID: UUID?
    @State private var kind = "Yıkama & tıraş"
    @State private var date = Date.now
    @State private var notes = ""
    @State private var hasNextDate = false
    @State private var nextDate = Calendar.current.date(byAdding: .day, value: 30, to: .now)!
    @State private var error: SaveError?
    @FocusState private var notesFocused: Bool

    init(pet: Pet? = nil, owner: PersonalProfile? = nil, kind: String? = nil) {
        fixedPet = pet
        ownerID = owner?.id ?? pet?.owner?.id
        _petID = State(initialValue: pet?.id)
        _kind = State(initialValue: kind ?? ((owner != nil || pet?.isPersonal == true) ? "Tarama" : "Yıkama & tıraş"))
    }

    private var availablePets: [Pet] {
        if let ownerID { return pets.filter { $0.isPersonal && $0.isActive && $0.owner?.id == ownerID } }
        return pets.filter(\.isVisible)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Yapılan bakım") {
                    if let pet = fixedPet {
                        Label(pet.name, systemImage: pet.symbol)
                    } else {
                        Picker("Hayvan", selection: $petID) {
                            Text("Seçin").tag(nil as UUID?)
                            ForEach(availablePets) { pet in
                                Text(ownerID == nil ? "\(pet.name) · \(pet.customer?.name ?? "")" : pet.name).tag(Optional(pet.id))
                            }
                        }
                    }
                    Picker("Bakım türü", selection: $kind) {
                        ForEach(["Yıkama & tıraş", "Yıkama", "Tarama", "Tırnak bakımı", "Kulak bakımı", "Kum değişimi", "Diğer"], id: \.self) { Text($0).tag($0) }
                    }
                    DatePicker("Bakım tarihi", selection: $date, in: ...Date.now, displayedComponents: .date)
                }
                Section("Not") {
                    TextField("Bakım nasıl geçti?", text: $notes, axis: .vertical)
                        .lineLimit(3...8).focused($notesFocused).accessibilityIdentifier("care.notes")
                }
                Section {
                    Toggle("Sonraki bakım için hatırlat", isOn: $hasNextDate).accessibilityIdentifier("care.nextDate")
                    if hasNextDate { DatePicker("Sonraki bakım", selection: $nextDate, in: date..., displayedComponents: .date) }
                } footer: { Text("Hatırlatma Günlük ekranında görünür. Telefon bildirimi gönderilmez.") }
            }
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .navigationTitle("Yeni bakım").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() }.accessibilityIdentifier("form.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }.disabled(petID == nil).accessibilityIdentifier("form.save")
                }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Bitti") { notesFocused = false } }
            }
            .task {
                if petID == nil { petID = availablePets.first?.id }
            }
            .onChange(of: date) { _, newDate in
                if nextDate <= newDate { nextDate = Calendar.current.date(byAdding: .day, value: 30, to: newDate)! }
            }
            .interactiveDismissDisabled()
            .saveErrorAlert($error)
        }.tint(Palette.green)
    }

    private func save() {
        guard let pet = availablePets.first(where: { $0.id == petID }) else { return }
        do {
            try StoreActions.addCare(kind: kind, date: date, notes: notes, nextDate: hasNextDate ? nextDate : nil, pet: pet, context: context)
            dismiss()
        } catch { self.error = SaveError(error) }
    }
}
