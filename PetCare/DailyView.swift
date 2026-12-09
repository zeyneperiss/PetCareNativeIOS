import SwiftUI
import SwiftData

struct DailyView: View {
    @Query private var profiles: [BusinessProfile]
    @Query private var customers: [Customer]
    @Query private var pets: [Pet]
    @Query private var records: [CareRecord]
    @Query private var reminders: [CareReminder]
    @State private var showsCareForm = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            let snapshot = DailySnapshot.make(customers: customers, pets: pets, records: records,
                                              reminders: reminders, now: timeline.date)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        BrandMark()
                        Text(profiles.first?.name ?? "PetCare").font(Typography.subtitle).foregroundStyle(Palette.muted)
                    }.padding(.bottom, 10)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Günlük").font(Typography.title).tracking(-0.6)
                            .foregroundStyle(Palette.green).accessibilityAddTraits(.isHeader)
                        Text(timeline.date, format: .dateTime.day().month(.wide).weekday(.wide))
                            .font(Typography.body).foregroundStyle(Palette.muted)
                    }.padding(.bottom, 24)
                    summary(snapshot).padding(.bottom, 17)
                    Button { showsCareForm = true } label: {
                        HStack(spacing: 9) {
                            Image("CarePlus").renderingMode(.template).accessibilityHidden(true)
                            Text("Bakım kaydet")
                        }
                    }
                    .buttonStyle(PetCarePrimaryButtonStyle())
                    .disabled(!pets.contains(where: \.isVisible)).accessibilityIdentifier("daily.addCare")
                    .padding(.bottom, 17)
                    todaySection(snapshot.today).padding(.bottom, 14)
                    if !snapshot.overdue.isEmpty {
                        reminderSection("Tarihi geçenler", reminders: snapshot.overdue, overdue: true).padding(.bottom, 14)
                    }
                    reminderSection("Yaklaşan bakımlar", reminders: snapshot.upcoming, overdue: false)
                }.padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 28)
            }.background(Palette.canvas)
        }
        .navigationTitle("Günlük").rootNavigationChromeHidden()
        .sheet(isPresented: $showsCareForm) { CareFormView() }
    }

    private func summary(_ snapshot: DailySnapshot) -> some View {
        let vertical = typeSize.isAccessibilitySize
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            Metric(value: snapshot.activeCustomerCount, title: "Müşteri")
            if !vertical { Rectangle().fill(Palette.border).frame(width: 1, height: 46).accessibilityHidden(true) }
            Metric(value: snapshot.activePetCount, title: "Hayvan")
            if !vertical { Rectangle().fill(Palette.border).frame(width: 1, height: 46).accessibilityHidden(true) }
            Metric(value: snapshot.today.count, title: "Bugünkü bakım")
        }
    }

    private func todaySection(_ records: [CareRecord]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Bugün yapılanlar").font(Typography.section).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader).padding(.bottom, 16)
            if records.isEmpty {
                EmptyCard(title: "Yeni bir gün", message: "Tamamlanan bakımlar burada görünür.", symbol: "sun.max")
            } else {
                ForEach(records) { record in
                    if let pet = record.pet {
                        NavigationLink { PetDetailView(pet: pet) } label: { CareRow(record: record) }.buttonStyle(.plain)
                        if record.id != records.last?.id { cardDivider }
                    }
                }
            }
        }.padding(.horizontal, 16).padding(.top, 13).padding(.bottom, 20).petCareCard()
    }

    private var cardDivider: some View {
        Rectangle().fill(Palette.border).frame(height: 1).padding(.top, 11).padding(.bottom, 7).accessibilityHidden(true)
    }

    private func reminderSection(_ title: String, reminders: [CareReminder], overdue: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(Typography.section).foregroundStyle(overdue ? .red : Palette.ink)
                .accessibilityAddTraits(.isHeader).padding(.bottom, 16)
            if reminders.isEmpty {
                EmptyCard(title: "Takviminiz sakin", message: "Önümüzdeki 14 güne ait bakım hatırlatmaları burada görünür.", symbol: "calendar")
            } else {
                ForEach(reminders) { reminder in
                    if let pet = reminder.pet {
                        NavigationLink { PetDetailView(pet: pet) } label: {
                            ReminderRow(reminder: reminder, pet: pet, overdue: overdue)
                        }.buttonStyle(.plain)
                        if reminder.id != reminders.last?.id { cardDivider }
                    }
                }
            }
        }.padding(.horizontal, 16).padding(.top, 13).padding(.bottom, 20).petCareCard()
    }
}

private struct Metric: View {
    let value: Int
    let title: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value, format: .number).font(Typography.font(30, .semibold, relativeTo: .largeTitle))
                .foregroundStyle(Palette.green).monospacedDigit()
            Text(title).font(Typography.subtitle).foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, minHeight: 60).accessibilityElement(children: .combine)
    }
}

private struct ReminderRow: View {
    let reminder: CareReminder
    let pet: Pet
    let overdue: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        HStack(spacing: 15) {
            PetAvatar(pet: pet)
            VStack(alignment: .leading, spacing: 4) {
                Text(pet.name).font(Typography.headline).foregroundStyle(Palette.ink)
                Text(reminder.kind).font(Typography.subtitle).foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if typeSize.isAccessibilitySize { date }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize { date }
            Image("ReminderChevron").foregroundStyle(Palette.muted).accessibilityHidden(true)
        }.frame(minHeight: 43).accessibilityElement(children: .combine)
    }
    private var date: some View {
        Text(reminder.dueDate, format: .dateTime.day().month(.abbreviated))
            .font(Typography.caption).foregroundStyle(overdue ? .red : Palette.muted)
    }
}
