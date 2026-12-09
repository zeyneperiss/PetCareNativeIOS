import Foundation
import SwiftData

struct CustomerInput {
    var name = ""
    var phone = ""
    var notes = ""

    init(customer: Customer? = nil) {
        name = customer?.name ?? ""
        phone = customer?.phone ?? ""
        notes = customer?.notes ?? ""
    }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedPhone: String { phone.trimmingCharacters(in: .whitespacesAndNewlines) }
    var validationMessage: String? {
        if trimmedName.isEmpty { return "Müşterinin adını yazın." }
        if !trimmedPhone.isEmpty {
            let allowed = CharacterSet.decimalDigits.union(CharacterSet(charactersIn: "+ ()-"))
            let count = trimmedPhone.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }.count
            if trimmedPhone.unicodeScalars.contains(where: { !allowed.contains($0) }) || !(7...15).contains(count) {
                return "Telefonu ülke koduyla veya yerel biçimde, 7–15 rakam kullanarak yazın."
            }
        }
        return nil
    }
}

struct DailySnapshot {
    let activeCustomerCount: Int
    let activePetCount: Int
    let today: [CareRecord]
    let upcoming: [CareReminder]
    let overdue: [CareReminder]

    static func make(
        customers: [Customer], pets: [Pet], records: [CareRecord], reminders: [CareReminder],
        now: Date = .now, calendar: Calendar = .current
    ) -> DailySnapshot {
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: start)!
        let horizon = calendar.date(byAdding: .day, value: 15, to: start)!
        let open = reminders.filter { !$0.isCompleted && $0.pet?.isVisible == true }
        return DailySnapshot(
            activeCustomerCount: customers.filter(\.isActive).count,
            activePetCount: pets.filter(\.isVisible).count,
            today: records.filter {
                $0.pet?.isVisible == true && $0.performedAt >= start && $0.performedAt < end
            }.sorted { $0.performedAt > $1.performedAt },
            upcoming: open.filter { $0.dueDate >= start && $0.dueDate < horizon }.sorted { $0.dueDate < $1.dueDate },
            overdue: open.filter { $0.dueDate < start }.sorted { $0.dueDate < $1.dueDate }
        )
    }
}

@MainActor
enum StoreActions {
    static func saveCustomer(_ input: CustomerInput, existing: Customer?, context: ModelContext) throws {
        if let message = input.validationMessage { throw InputError(message: message) }
        let customer = existing ?? Customer(name: input.trimmedName)
        if existing == nil { context.insert(customer) }
        customer.name = input.trimmedName
        customer.phone = input.trimmedPhone
        customer.notes = input.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        customer.updatedAt = .now
        try save(context)
    }

    static func setActive(_ active: Bool, customer: Customer, context: ModelContext) throws {
        customer.isActive = active
        customer.updatedAt = .now
        try save(context)
    }

    static func addPet(name: String, species: String, breed: String, notes: String, customer: Customer, context: ModelContext) throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, customer.isActive else {
            throw InputError(message: "Aktif bir müşteri için hayvan adı yazın.")
        }
        let pet = Pet(name: cleanName, species: species, breed: breed.trimmingCharacters(in: .whitespacesAndNewlines),
                      notes: notes.trimmingCharacters(in: .whitespacesAndNewlines), customer: customer)
        context.insert(pet)
        try save(context)
    }

    static func addCare(kind: String, date: Date, notes: String, nextDate: Date?, pet: Pet, context: ModelContext) throws {
        guard pet.canRecordCare else { throw InputError(message: "Arşivdeki bir hayvana bakım eklenemez.") }
        guard !kind.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, date <= Date.now else {
            throw InputError(message: "Yapılan bakımın türünü ve geçmiş ya da bugünkü tarihini seçin.")
        }
        if let nextDate, nextDate <= date {
            throw InputError(message: "Sonraki bakım tarihi, yapılan bakımın tarihinden sonra olmalı.")
        }
        context.insert(CareRecord(kind: kind, performedAt: date,
                                  notes: notes.trimmingCharacters(in: .whitespacesAndNewlines), pet: pet))
        // Only reminders due by this care are fulfilled; an early entry does not erase a later reminder.
        for reminder in pet.reminders where reminder.kind == kind && !reminder.isCompleted && reminder.dueDate <= date {
            reminder.isCompleted = true
        }
        if let nextDate { context.insert(CareReminder(kind: kind, dueDate: nextDate, pet: pet)) }
        try save(context)
    }

    static func save(_ context: ModelContext) throws {
        do { try context.save() } catch {
            context.rollback()
            throw error
        }
    }
}

struct InputError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
enum DataBootstrap {
    static let schema = Schema([BusinessProfile.self, Customer.self, Pet.self, CareRecord.self, CareReminder.self,
                                PersonalProfile.self, SupplyItem.self, SupplyEntry.self])

    static func makeContainer() throws -> ModelContainer {
        let configuration: ModelConfiguration
        if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
            let directory = URL.applicationSupportDirectory.appending(path: "PetCareUITestStore", directoryHint: .isDirectory)
            if ProcessInfo.processInfo.arguments.contains("--reset-test-store"), FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.removeItem(at: directory)
            }
            if ProcessInfo.processInfo.arguments.contains("--reset-test-store") {
                AppPreferences.defaults.removePersistentDomain(forName: AppPreferences.testSuite)
            }
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            configuration = ModelConfiguration("UITests", schema: schema, url: directory.appending(path: "test.store"),
                                               cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        }
        let container = try ModelContainer(for: schema, configurations: [configuration])
        container.mainContext.autosaveEnabled = false
        if ProcessInfo.processInfo.arguments.contains("--ui-testing"), ProcessInfo.processInfo.arguments.contains("--business-demo") {
            try seedIfNeeded(context: container.mainContext)
            AppPreferences.defaults.set("business", forKey: "workspace")
        }
        return container
    }

    static func seedIfNeeded(context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<BusinessProfile>()) == 0 else { return }
        context.insert(BusinessProfile(name: "Pati Bakım"))
        let elif = Customer(name: "Elif Yılmaz", phone: "+90 555 010 20 30", notes: "Teslim almadan önce haber verilmesini istiyor.")
        let deniz = Customer(name: "Deniz Kaya", phone: "+90 555 010 40 50")
        let selin = Customer(name: "Selin Demir", phone: "+90 555 010 60 70")
        let mert = Customer(name: "Mert Aydın", phone: "+90 555 010 80 90")
        for customer in [elif, deniz, selin, mert] { context.insert(customer) }
        let luna = Pet(name: "Luna", species: "Köpek", breed: "Golden Retriever", notes: "Kurutma sırasında kısa molalar verilebilir.", customer: elif)
        let milo = Pet(name: "Milo", species: "Kedi", breed: "British Shorthair", customer: deniz)
        let coco = Pet(name: "Coco", species: "Köpek", breed: "Toy Poodle", customer: selin)
        let zeytin = Pet(name: "Zeytin", species: "Kedi", breed: "Tekir", customer: mert)
        let lokum = Pet(name: "Lokum", species: "Kedi", customer: elif)
        for pet in [luna, milo, coco, zeytin, lokum] { context.insert(pet) }
        let calendar = Calendar.current
        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: .now))!
        }
        context.insert(CareRecord(kind: "Yıkama & tıraş", performedAt: day(0), notes: "Bakım tamamlandı. Tüyler tarandı.", pet: luna))
        context.insert(CareRecord(kind: "Tırnak bakımı", performedAt: day(0), notes: "Sakin ve rahat bir bakım.", pet: milo))
        context.insert(CareRecord(kind: "Yıkama & tıraş", performedAt: day(-25), pet: luna))
        context.insert(CareRecord(kind: "Tarama", performedAt: day(-12), pet: coco))
        context.insert(CareReminder(kind: "Yıkama & tıraş", dueDate: day(2), pet: coco))
        context.insert(CareReminder(kind: "Tarama", dueDate: day(5), pet: zeytin))
        try context.save()
    }
}
