import SwiftUI
import SwiftData

struct PersonalRoot: View {
    let owner: PersonalProfile
    var body: some View {
        TabView {
            NavigationStack { PersonalTodayView(owner: owner) }
                .tabItem { Label("Bugün", systemImage: "square.grid.2x2") }
            NavigationStack { PersonalPetsView(owner: owner) }
                .tabItem { Label("Hayvanlarım", systemImage: "pawprint") }
            NavigationStack { SuppliesView(owner: owner) }
                .tabItem { Label("Takip", systemImage: "shippingbox") }
            NavigationStack { PersonalSettingsView(owner: owner) }
                .tabItem { Label("Profil", systemImage: "person.crop.circle") }
        }
    }
}

struct PersonalPageHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
            layout {
                BrandMark()
                if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                Text("KİŞİSEL ALAN").font(Typography.caption).foregroundStyle(Palette.muted)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(Typography.title)
                Text(subtitle).font(Typography.subheadline).foregroundStyle(Palette.muted)
            }
        }
    }
}

private enum PersonalHomeSheet: Identifiable {
    case pet, care, reminder(CareReminder)
    var id: String {
        switch self {
        case .pet: return "pet"
        case .care: return "care"
        case .reminder(let reminder): return reminder.id.uuidString
        }
    }
}

struct PersonalTodayView: View {
    let owner: PersonalProfile
    @Query(sort: \Pet.name) private var pets: [Pet]
    @Query private var records: [CareRecord]
    @Query private var reminders: [CareReminder]
    @Query private var supplies: [SupplyItem]
    @State private var sheet: PersonalHomeSheet?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            let snapshot = PersonalSnapshot.make(owner: owner, pets: pets, records: records,
                                                  reminders: reminders, supplies: supplies, now: timeline.date)
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    PersonalPageHeader(title: "Bugün", subtitle: timeline.date.formatted(.dateTime.day().month(.wide).weekday(.wide)))
                    if snapshot.pets.isEmpty {
                        VStack(alignment: .leading, spacing: 18) {
                            AnimalIcon(species: "Kedi", size: 36)
                            Text("Onun hikâyesi burada başlasın.").font(Typography.detailTitle)
                            Text("Hayvanınızın profilini ekleyin; bakımlarını, mamasını ve kumunu tek yerden takip edin.")
                                .font(Typography.body).foregroundStyle(Palette.muted)
                            Button("İlk hayvanımı ekle") { sheet = .pet }.buttonStyle(PetCarePrimaryButtonStyle())
                                .accessibilityIdentifier("personal.firstPet")
                        }.padding(22).background(Palette.sage, in: RoundedRectangle(cornerRadius: 18))
                    } else {
                        summary(snapshot)
                        Button { sheet = .care } label: { Label("Bakım kaydet", systemImage: "plus") }
                            .buttonStyle(PetCarePrimaryButtonStyle()).accessibilityIdentifier("personal.addCare")
                        sectionTitle("Hayvanlarım", count: snapshot.pets.count)
                        ForEach(snapshot.pets) { pet in
                            NavigationLink { PersonalPetDetailView(pet: pet, owner: owner) } label: { PersonalPetRow(pet: pet) }
                                .buttonStyle(.plain)
                        }
                        if !snapshot.lowSupplies.isEmpty {
                            sectionTitle("Alışveriş zamanı", count: snapshot.lowSupplies.count)
                            ForEach(snapshot.lowSupplies) { item in
                                NavigationLink { SupplyDetailView(item: item) } label: { SupplySummaryRow(item: item) }
                                    .buttonStyle(.plain)
                            }
                        }
                        sectionTitle("Bakım planı", count: snapshot.reminders.count)
                        if snapshot.reminders.isEmpty {
                            EmptyCard(title: "Planınız açık", message: "Bakım kaydederken bir sonraki tarihi ekleyebilirsiniz.", symbol: "calendar")
                                .petCareCard()
                        }
                        ForEach(snapshot.reminders) { reminder in
                            Button { sheet = .reminder(reminder) } label: { PersonalReminderRow(reminder: reminder) }
                                .buttonStyle(.plain)
                        }
                        sectionTitle("Bugün tamamlananlar", count: snapshot.today.count)
                        if snapshot.today.isEmpty {
                            EmptyCard(title: "Yeni bir gün", message: "Kaydettiğiniz bakımlar burada görünecek.", symbol: "checkmark.circle")
                                .petCareCard()
                        }
                        ForEach(snapshot.today) { record in CareRow(record: record).padding(16).petCareCard() }
                    }
                }.padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 28)
            }.background(Palette.canvas).rootNavigationChromeHidden()
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .pet: PersonalPetFormView(owner: owner)
            case .care: CareFormView(owner: owner)
            case .reminder(let reminder): CareFormView(pet: reminder.pet, owner: owner, kind: reminder.kind)
            }
        }
    }

    private func summary(_ snapshot: PersonalSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Küçük rutinler, iyi bir yaşam.").font(Typography.detailTitle)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 28) { metrics(snapshot) }
                VStack(alignment: .leading, spacing: 16) { metrics(snapshot) }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(22)
            .background(Palette.sage, in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder private func metrics(_ snapshot: PersonalSnapshot) -> some View {
        metric("Dostum", value: snapshot.pets.count)
        metric("Bakım planı", value: snapshot.reminders.count)
        metric("Azalan ürün", value: snapshot.lowSupplies.count)
    }

    private func metric(_ label: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value, format: .number).font(Typography.font(28, .semibold, relativeTo: .title))
            Text(label).font(Typography.subtitle).foregroundStyle(Palette.muted)
        }.accessibilityElement(children: .combine)
    }

    private func sectionTitle(_ title: String, count: Int) -> some View {
        HStack { Text(title).font(Typography.section); Spacer(); Text("\(count)").font(Typography.subtitle).foregroundStyle(Palette.muted) }
    }
}

struct PersonalPetsView: View {
    let owner: PersonalProfile
    @Query(sort: \Pet.name) private var pets: [Pet]
    @State private var showsAdd = false
    @State private var search = ""
    private var ownPets: [Pet] {
        pets.filter { $0.isPersonal && $0.isActive && $0.owner?.id == owner.id &&
            (search.isEmpty || $0.name.localizedStandardContains(search) || $0.breed.localizedStandardContains(search)) }
    }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                PersonalPageHeader(title: "Hayvanlarım", subtitle: "Her birinin rutini, kendine özel.")
                Button { showsAdd = true } label: { Label("Hayvan ekle", systemImage: "plus") }
                    .buttonStyle(PetCarePrimaryButtonStyle()).accessibilityIdentifier("personal.addPet")
                HStack {
                    Image(systemName: "magnifyingglass").accessibilityHidden(true)
                    TextField("Ad veya cins ara", text: $search).textInputAutocapitalization(.never)
                        .accessibilityIdentifier("personal.search")
                }.padding(14).background(Palette.field, in: RoundedRectangle(cornerRadius: 12))
                if ownPets.isEmpty {
                    EmptyCard(title: search.isEmpty ? "İlk dostunuzu ekleyin" : "Sonuç bulunamadı",
                              message: search.isEmpty ? "Bir işletme veya müşteri kaydı oluşturmanız gerekmez." : "Başka bir ad veya cins deneyin.", symbol: "pawprint")
                }
                ForEach(ownPets) { pet in
                    NavigationLink { PersonalPetDetailView(pet: pet, owner: owner) } label: { PersonalPetRow(pet: pet) }
                        .buttonStyle(.plain)
                }
            }.padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 28)
        }
        .background(Palette.canvas).rootNavigationChromeHidden()
        .sheet(isPresented: $showsAdd) { PersonalPetFormView(owner: owner) }
    }
}

struct PersonalPetRow: View {
    let pet: Pet
    var body: some View {
        HStack(spacing: 14) {
            PetAvatar(pet: pet, size: 52)
            VStack(alignment: .leading, spacing: 5) {
                Text(pet.name).font(Typography.headline)
                Text(pet.subtitle).font(Typography.subtitle).foregroundStyle(Palette.muted)
            }.frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(Typography.caption).foregroundStyle(Palette.muted)
        }.padding(18).petCareCard().accessibilityElement(children: .combine)
    }
}

struct PersonalReminderRow: View {
    let reminder: CareReminder
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("\(reminder.pet?.name ?? "") · \(reminder.kind)").font(Typography.headline)
            HStack {
                Text(reminder.dueDate, format: .dateTime.day().month(.wide).year())
                if reminder.dueDate < Calendar.current.startOfDay(for: .now) { Text("· Gecikti") }
            }.font(Typography.subtitle).foregroundStyle(Palette.muted)
            Label("Bakım kaydet", systemImage: "plus.circle").font(Typography.subheadline).foregroundStyle(Palette.green)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(18).petCareCard()
    }
}
