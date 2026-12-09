import SwiftUI
import SwiftData

struct SuppliesView: View {
    let owner: PersonalProfile
    @Query(sort: \SupplyItem.name) private var items: [SupplyItem]
    @Query private var pets: [Pet]
    @State private var category = "Tümü"
    @State private var showsAdd = false
    private var ownPets: [Pet] { pets.filter { $0.isPersonal && $0.isActive && $0.owner?.id == owner.id } }
    private var visible: [SupplyItem] {
        items.filter { $0.pet?.owner?.id == owner.id && $0.pet?.isPersonal == true && $0.pet?.isActive == true &&
            (category == "Tümü" || $0.category == category) }
    }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                PersonalPageHeader(title: "Mama ve kum", subtitle: "Ne kaldı, ne zaman alındı? Hepsi burada.")
                Button { showsAdd = true } label: { Label("Ürün ekle", systemImage: "plus") }
                    .buttonStyle(PetCarePrimaryButtonStyle()).disabled(ownPets.isEmpty)
                    .accessibilityIdentifier("supply.add")
                Picker("Ürün türü", selection: $category) {
                    ForEach(["Tümü", "Mama", "Kum"], id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.segmented)
                if visible.isEmpty {
                    EmptyCard(title: ownPets.isEmpty ? "Önce hayvanınızı ekleyin" : "Takip burada başlar",
                              message: ownPets.isEmpty ? "Hayvanlarım sekmesinden ilk profilini oluşturabilirsiniz." : "Mama veya kum ürününü ve elinizdeki miktarı girin. Alım ve kullanım ekledikçe miktar güncellenir.", symbol: "shippingbox")
                }
                ForEach(visible) { item in
                    NavigationLink { SupplyDetailView(item: item) } label: { SupplySummaryRow(item: item) }
                        .buttonStyle(.plain).accessibilityIdentifier("supply.item.\(item.id)")
                }
                Text("Miktarlar girdiğiniz kayıtlara göre hesaplanır.").font(Typography.caption).foregroundStyle(Palette.muted)
            }.padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 28)
        }
        .background(Palette.canvas).rootNavigationChromeHidden()
        .sheet(isPresented: $showsAdd) { SupplyFormView(owner: owner) }
    }
}

struct SupplySummaryRow: View {
    let item: SupplyItem
    var isCard = true
    var body: some View {
        if isCard { content.padding(18).petCareCard() }
        else { content.padding(.vertical, 6) }
    }
    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: item.symbol).font(.system(size: 22)).foregroundStyle(Palette.green)
                    .padding(10).background(Palette.sage, in: RoundedRectangle(cornerRadius: 12)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name).font(Typography.headline)
                    Text("\(item.pet?.name ?? "") · \(item.category)").font(Typography.subtitle).foregroundStyle(Palette.muted)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            Text("\(Quantity.text(item.stock)) \(item.unit) kaldı").font(Typography.detailTitle)
                .accessibilityIdentifier("supply.stock")
            if item.isLow {
                Label("Azaldı · Yenileme zamanı", systemImage: "exclamationmark.circle")
                    .font(Typography.subtitle).foregroundStyle(Palette.green)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SupplyFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let owner: PersonalProfile
    private let fixedPet: Pet?
    @Query(sort: \Pet.name) private var pets: [Pet]
    @State private var petID: UUID?
    @State private var input = SupplyInput()
    @State private var error: SaveError?
    init(owner: PersonalProfile, pet: Pet? = nil) {
        self.owner = owner
        fixedPet = pet
        _petID = State(initialValue: pet?.id)
    }
    private var ownPets: [Pet] { pets.filter { $0.isPersonal && $0.isActive && $0.owner?.id == owner.id } }
    var body: some View {
        NavigationStack {
            Form {
                Section("Ürün bilgisi") {
                    if let pet = fixedPet { Label(pet.name, systemImage: pet.symbol) }
                    else {
                        Picker("Hayvan", selection: $petID) {
                            Text("Seçin").tag(nil as UUID?)
                            ForEach(ownPets) { Text($0.name).tag(Optional($0.id)) }
                        }
                    }
                    Picker("Tür", selection: $input.category) {
                        ForEach(SupplyCategory.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.accessibilityIdentifier("supply.category")
                    TextField("Ürün adı veya marka", text: $input.name).accessibilityIdentifier("supply.name")
                    Picker("Birim", selection: $input.unit) {
                        ForEach(input.category.units, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    TextField("Elimdeki miktar", text: $input.stock).keyboardType(.decimalPad).accessibilityIdentifier("supply.amount")
                    TextField("Azaldı sayılacak miktar", text: $input.threshold).keyboardType(.decimalPad).accessibilityIdentifier("supply.threshold")
                } header: { Text("Miktar · \(input.unit)") } footer: {
                    Text("Miktar bu sınıra indiğinde Bugün ekranında alışveriş hatırlatması görünür. Örneğin 2 kg mama için alt sınır 0,5 kg olabilir.")
                }
                if !input.name.isEmpty, let message = input.validationMessage { Section { Text(message).foregroundStyle(Palette.muted) } }
            }
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .navigationTitle("Yeni ürün").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() }.accessibilityIdentifier("form.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        guard let pet = ownPets.first(where: { $0.id == petID }) else { return }
                        do { try StoreActions.addSupply(input, pet: pet, context: context); dismiss() }
                        catch { self.error = SaveError(error) }
                    }.disabled(input.validationMessage != nil || petID == nil).accessibilityIdentifier("form.save")
                }
            }
            .task { if petID == nil { petID = ownPets.first?.id } }
            .onChange(of: input.category) { input.unit = input.category.units[0] }
            .interactiveDismissDisabled().saveErrorAlert($error)
        }.tint(Palette.green)
    }
}

struct SupplyDetailView: View {
    let item: SupplyItem
    @State private var showsEntry = false
    var body: some View {
        List {
            Section {
                SupplySummaryRow(item: item, isCard: false)
                LabeledContent("Alt sınır", value: "\(Quantity.text(item.lowThreshold)) \(item.unit)")
                Button { showsEntry = true } label: { Label("Alım / kullanım kaydet", systemImage: "plus.circle") }
                    .accessibilityIdentifier("supply.record")
            }
            Section {
                ForEach(item.entries.sorted { $0.performedAt > $1.performedAt }) { entry in
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(entry.kind).font(Typography.headline)
                            Spacer()
                            Text("\(entry.kind == "Kullanım" ? "−" : entry.kind == "Alım" ? "+" : "")\(Quantity.text(entry.amount)) \(item.unit)")
                                .font(Typography.headline).foregroundStyle(Palette.green)
                        }
                        Text(entry.performedAt, format: .dateTime.day().month(.wide).year().hour().minute())
                            .font(Typography.subtitle).foregroundStyle(Palette.muted)
                        if !entry.notes.isEmpty { Text(entry.notes).font(Typography.subheadline) }
                    }.padding(.vertical, 6)
                }
            } header: { Text("Hareket geçmişi") } footer: {
                Text("Sayım, elinizdeki gerçek miktarı düzeltir; önceki hareketleri korur.")
            }
        }
        .navigationTitle(item.name).navigationBarTitleDisplayMode(.inline).detailNavigationChromeVisible()
        .scrollContentBackground(.hidden).background(Palette.canvas)
        .sheet(isPresented: $showsEntry) { SupplyEntryForm(item: item) }
    }
}

private struct SupplyEntryForm: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let item: SupplyItem
    @State private var kind = "Kullanım"
    @State private var amount = ""
    @State private var date = Date.now
    @State private var notes = ""
    @State private var error: SaveError?
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("İşlem", selection: $kind) {
                        ForEach(["Kullanım", "Alım", "Sayım"], id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(.segmented).accessibilityIdentifier("supply.operation")
                    TextField("Miktar · \(item.unit)", text: $amount).keyboardType(.decimalPad).accessibilityIdentifier("supply.entryAmount")
                    if kind != "Sayım" { DatePicker("Tarih", selection: $date, in: ...Date.now, displayedComponents: .date) }
                } header: { Text(item.name) } footer: {
                    Text(kind == "Sayım" ? "Elinizdeki gerçek toplam miktarı yazın. Kayıtlı miktar bu değerle güncellenir." : "Elinizde \(Quantity.text(item.stock)) \(item.unit) var. Tüm hareketleri bu birimle girin.")
                }
                Section("Not") { TextField("İsteğe bağlı not", text: $notes, axis: .vertical).lineLimit(2...5) }
            }
            .navigationTitle("Miktar kaydet").navigationBarTitleDisplayMode(.inline)
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() }.accessibilityIdentifier("form.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        do { try StoreActions.recordSupply(item: item, kind: kind, amount: amount, date: kind == "Sayım" ? .now : date, notes: notes, context: context); dismiss() }
                        catch { self.error = SaveError(error) }
                    }.disabled(Quantity.parse(amount) == nil || (kind != "Sayım" && Quantity.parse(amount) == 0))
                        .accessibilityIdentifier("form.save")
                }
            }.interactiveDismissDisabled().saveErrorAlert($error)
        }.tint(Palette.green)
    }
}
