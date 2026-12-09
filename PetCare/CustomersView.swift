import SwiftUI
import SwiftData

private enum CustomerSheet: Identifiable {
    case add
    case edit(Customer)
    var id: String {
        switch self { case .add: "add"; case .edit(let customer): customer.id.uuidString }
    }
}

struct CustomersView: View {
    @Query(sort: \Customer.name) private var customers: [Customer]
    @State private var search = ""
    @State private var showsArchive = false
    @State private var sheet: CustomerSheet?
    @State private var selectedCustomer: Customer?
    @FocusState private var searchFocused: Bool

    private var filtered: [Customer] {
        customers.filter { customer in
            customer.isActive != showsArchive && (
                search.isEmpty || customer.name.localizedStandardContains(search) ||
                customer.phone.localizedStandardContains(search) ||
                customer.pets.contains { $0.name.localizedStandardContains(search) }
            )
        }
    }

    var body: some View {
        List {
            header
                .listRowInsets(EdgeInsets(top: 20, leading: 24, bottom: 0, trailing: 24))
                .listRowSeparator(.hidden).listRowBackground(Palette.canvas)
            if filtered.isEmpty {
                VStack(spacing: 16) {
                    EmptyCard(
                        title: search.isEmpty ? (showsArchive ? "Arşiviniz boş" : "İlk müşterinizle başlayın") : "Sonuç bulunamadı",
                        message: search.isEmpty ? (showsArchive ? "Arşivlediğiniz kayıtların geçmişi burada korunur." : "Yeni bir müşteri ekleyerek hayvanlarını ve bakımlarını takip edin.") : "Müşteri adı, telefon veya hayvan adıyla arayın.",
                        symbol: search.isEmpty ? "person.crop.circle.badge.plus" : "magnifyingglass")
                    if search.isEmpty && !showsArchive {
                        Button("Müşteri ekle") { sheet = .add }.buttonStyle(PetCarePrimaryButtonStyle())
                    }
                }
                .listRowInsets(EdgeInsets(top: 16, leading: 24, bottom: 24, trailing: 24))
                .listRowSeparator(.hidden).listRowBackground(Palette.canvas)
            } else {
                ForEach(filtered) { customer in
                    Button { searchFocused = false; selectedCustomer = customer } label: {
                        CustomerListRow(customer: customer)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("customer.\(customer.id)")
                    .accessibilityHint("Müşteri detayını açar")
                    .listRowInsets(EdgeInsets(top: 18, leading: 24, bottom: 24, trailing: 24))
                    .listRowSeparatorTint(Palette.border)
                    .listRowBackground(Palette.canvas)
                }
            }
        }
        .listStyle(.plain).listRowSpacing(0)
        .environment(\.defaultMinListRowHeight, 0)
        .contentMargins(.top, 0, for: .scrollContent)
        .scrollDismissesKeyboard(.interactively)
        .scrollContentBackground(.hidden).background(Palette.canvas)
        .navigationTitle("Müşteriler").rootNavigationChromeHidden()
        .navigationDestination(item: $selectedCustomer) { CustomerDetailView(customer: $0) }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .add: CustomerFormView()
            case .edit(let customer): CustomerFormView(customer: customer)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                BrandMark()
                Spacer(minLength: 8)
                Button { searchFocused = false; sheet = .add } label: {
                    Image("AddCustomer").foregroundStyle(Palette.green)
                        .frame(minWidth: 44, minHeight: 44, alignment: .topTrailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel("Müşteri ekle").accessibilityIdentifier("customers.add")
            }.padding(.bottom, 11)

            Text("Müşteriler").font(Typography.title).tracking(-0.6).foregroundStyle(Palette.green)
                .accessibilityAddTraits(.isHeader).padding(.bottom, 22)

            HStack(spacing: 11) {
                Image("CustomerSearch").foregroundStyle(Palette.muted).accessibilityHidden(true)
                TextField("Müşteri veya hayvan ara", text: $search,
                          prompt: Text("Müşteri veya hayvan ara").foregroundStyle(Palette.muted))
                    .font(Typography.subheadline).foregroundStyle(Palette.ink)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .submitLabel(.search).focused($searchFocused)
                    .onSubmit { searchFocused = false }
                    .accessibilityIdentifier("customers.search")
                if !search.isEmpty {
                    Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Palette.muted) }
                        .accessibilityLabel("Aramayı temizle").buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14).frame(minHeight: 44)
            .background(Palette.field, in: RoundedRectangle(cornerRadius: 12)).padding(.bottom, 15)

            Picker("Kayıtlar", selection: $showsArchive) {
                Text("Aktif").tag(false)
                Text("Arşiv").tag(true)
            }
            .pickerStyle(.segmented).frame(minHeight: 42)
            .accessibilityIdentifier("customers.filter").padding(.bottom, 22)

            Text("\(filtered.count) \(showsArchive ? "arşivlenmiş" : "aktif") müşteri")
                .font(Typography.font(16)).foregroundStyle(Palette.muted).padding(.bottom, 20)
            Rectangle().fill(Palette.border).frame(height: 1).accessibilityHidden(true)
        }
    }
}

private struct CustomerListRow: View {
    let customer: Customer
    @Environment(\.dynamicTypeSize) private var typeSize
    private var pets: [Pet] { customer.pets.sorted { $0.createdAt < $1.createdAt } }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 17))
        layout {
            CustomerAvatar(customer: customer)
            VStack(alignment: .leading, spacing: 6) {
                Text(customer.name).font(Typography.font(18, .medium, relativeTo: .headline))
                    .foregroundStyle(Palette.ink).fixedSize(horizontal: false, vertical: true)
                if pets.isEmpty {
                    Text("Henüz hayvan eklenmedi").font(Typography.subtitle).foregroundStyle(Palette.muted)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) {
                            ForEach(pets) { pet in
                                if pet.id != pets.first?.id { Text("·").foregroundStyle(Palette.muted) }
                                petLabel(pet)
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(pets) { petLabel($0) }
                        }
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                Image("CustomerChevron").foregroundStyle(Palette.green).accessibilityHidden(true)
            }
        }.contentShape(Rectangle()).accessibilityElement(children: .combine)
    }

    private func petLabel(_ pet: Pet) -> some View {
        HStack(spacing: 8) {
            AnimalIcon(species: pet.species, role: .inline, size: 20)
            Text(pet.name).font(Typography.font(14, relativeTo: .subheadline)).foregroundStyle(Palette.muted)
        }
    }
}

struct CustomerDetailView: View {
    @Environment(\.modelContext) private var context
    let customer: Customer
    @State private var sheet: CustomerSheet?
    @State private var showsPetForm = false
    @State private var confirmsArchive = false
    @State private var error: SaveError?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    CustomerAvatar(customer: customer)
                    Text(customer.name).font(Typography.detailTitle).textSelection(.enabled)
                    Label(customer.isActive ? "Aktif müşteri" : "Arşivde", systemImage: customer.isActive ? "checkmark.circle" : "archivebox")
                        .font(Typography.subheadline).foregroundStyle(customer.isActive ? Palette.green : .secondary)
                }.padding(.vertical, 10)
                if !customer.phone.isEmpty {
                    Label(customer.phone, systemImage: "phone").textSelection(.enabled)
                }
                if !customer.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Müşteri notu").font(Typography.caption).foregroundStyle(Palette.muted)
                        Text(customer.notes)
                    }.padding(.vertical, 4)
                }
            }
            Section {
                if customer.pets.isEmpty {
                    EmptyCard(title: "İlk dostunu ekleyin", message: "Bu müşterinin hayvanları ve bakım geçmişleri burada yer alacak.", symbol: "pawprint")
                } else {
                    ForEach(customer.pets.sorted { $0.name < $1.name }) { pet in
                        NavigationLink { PetDetailView(pet: pet) } label: {
                            HStack(spacing: 12) {
                                PetAvatar(pet: pet)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(pet.name).font(Typography.headline)
                                    Text(pet.subtitle).font(Typography.subheadline).foregroundStyle(Palette.muted)
                                }
                            }.padding(.vertical, 5)
                        }
                    }
                }
                if customer.isActive {
                    Button { showsPetForm = true } label: { Label("Hayvan ekle", systemImage: "plus") }
                        .accessibilityIdentifier("customer.addPet")
                }
            } header: { Text("Hayvanları · \(customer.pets.count)") }
            Section {
                Button {
                    if customer.isActive { confirmsArchive = true }
                    else { changeActive(true) }
                } label: {
                    Label(customer.isActive ? "Müşteriyi arşivle" : "Yeniden aktifleştir", systemImage: customer.isActive ? "archivebox" : "arrow.uturn.backward")
                }
                .foregroundStyle(customer.isActive ? .secondary : Palette.green)
                .accessibilityIdentifier("customer.archive")
            } footer: {
                Text("Arşivleme bakım geçmişini korur. Müşteri ve hayvanları günlük aktif görünümden çıkarılır.")
            }
        }
        .scrollContentBackground(.hidden).background(Palette.canvas)
        .navigationTitle("Müşteri").navigationBarTitleDisplayMode(.inline).detailNavigationChromeVisible()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Düzenle") { sheet = .edit(customer) }.accessibilityIdentifier("customer.edit")
            }
        }
        .sheet(item: $sheet) { _ in CustomerFormView(customer: customer) }
        .sheet(isPresented: $showsPetForm) { PetFormView(customer: customer) }
        .confirmationDialog("Müşteri arşivlensin mi?", isPresented: $confirmsArchive, titleVisibility: .visible) {
            Button("Arşivle", role: .destructive) { changeActive(false) }
            Button("Vazgeç", role: .cancel) {}
        } message: { Text("Hayvanları ve bakım geçmişi korunacak. Daha sonra yeniden aktifleştirebilirsiniz.") }
        .saveErrorAlert($error)
    }

    private func changeActive(_ active: Bool) {
        do { try StoreActions.setActive(active, customer: customer, context: context) }
        catch { self.error = SaveError(error) }
    }
}

struct CustomerFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let customer: Customer?
    @State private var input: CustomerInput
    @State private var error: SaveError?
    @FocusState private var focusedField: Field?
    private enum Field { case name, phone, notes }

    init(customer: Customer? = nil) {
        self.customer = customer
        // A fresh sheet owns this draft; typing never mutates the persisted customer.
        _input = State(initialValue: CustomerInput(customer: customer))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Ad soyad", text: $input.name)
                        .textContentType(.name).textInputAutocapitalization(.words).focused($focusedField, equals: .name)
                        .submitLabel(.next).onSubmit { focusedField = .phone }.accessibilityIdentifier("customer.name")
                    TextField("Telefon (isteğe bağlı)", text: $input.phone)
                        .keyboardType(.phonePad).textContentType(.telephoneNumber).focused($focusedField, equals: .phone)
                        .accessibilityIdentifier("customer.phone")
                } header: { Text("İletişim bilgileri") } footer: {
                    Text("Telefonu daha sonra da ekleyebilirsiniz.")
                }
                Section("Not") {
                    TextField("Bilmeniz gereken bir şey var mı?", text: $input.notes, axis: .vertical)
                        .lineLimit(3...8).focused($focusedField, equals: .notes).accessibilityIdentifier("customer.notes")
                }
                if !input.trimmedName.isEmpty, let message = input.validationMessage {
                    Section { Text(message).foregroundStyle(.red).font(Typography.subheadline) }
                }
            }
            .scrollContentBackground(.hidden).background(Palette.canvas)
            .navigationTitle(customer == nil ? "Yeni müşteri" : "Müşteriyi düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }.accessibilityIdentifier("form.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }.disabled(input.validationMessage != nil).accessibilityIdentifier("form.save")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Bitti") { focusedField = nil }
                }
            }
            .interactiveDismissDisabled(input.name != (customer?.name ?? "") || input.phone != (customer?.phone ?? "") || input.notes != (customer?.notes ?? ""))
            .saveErrorAlert($error)
        }
        .tint(Palette.green)
    }

    private func save() {
        do { try StoreActions.saveCustomer(input, existing: customer, context: context); dismiss() }
        catch { self.error = SaveError(error) }
    }
}
