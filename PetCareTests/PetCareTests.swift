import XCTest
import SwiftData
@testable import PetCare

@MainActor
final class PetCareTests: XCTestCase {
    // The context does not keep this test container alive on every supported OS.
    private var retainedContainers: [ModelContainer] = []

    private func container() throws -> ModelContainer {
        let config = ModelConfiguration(schema: DataBootstrap.schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: DataBootstrap.schema, configurations: [config])
        container.mainContext.autosaveEnabled = false
        retainedContainers.append(container)
        return container
    }

    func testCustomerValidationAcceptsFormattedPhoneAndRejectsBlankName() {
        var input = CustomerInput()
        input.name = "  Ada Yılmaz  "
        input.phone = "+90 (555) 010-20-30"
        XCTAssertNil(input.validationMessage)
        XCTAssertEqual(input.trimmedName, "Ada Yılmaz")
        input.name = " \n "
        XCTAssertNotNil(input.validationMessage)
        input.name = "Ada"
        input.phone = "beni ara"
        XCTAssertNotNil(input.validationMessage)
        input.phone = ""
        XCTAssertNil(input.validationMessage)
    }

    func testDraftDoesNotMutateSavedCustomerUntilSave() throws {
        let context = try container().mainContext
        let customer = Customer(name: "Elif", notes: "Eski not")
        context.insert(customer)
        try context.save()
        var draft = CustomerInput(customer: customer)
        draft.name = "Deniz"
        draft.notes = "Yeni not"
        XCTAssertEqual(customer.name, "Elif")
        XCTAssertEqual(customer.notes, "Eski not")
        try StoreActions.saveCustomer(draft, existing: customer, context: context)
        XCTAssertEqual(customer.name, "Deniz")
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Customer>()), 1)
    }

    func testArchivePreservesPetAndCareHistoryAndExcludesDailyCounts() throws {
        let context = try container().mainContext
        let customer = Customer(name: "Elif")
        let pet = Pet(name: "Luna", species: "Köpek", customer: customer)
        let record = CareRecord(kind: "Tarama", performedAt: .now, pet: pet)
        context.insert(customer)
        context.insert(pet)
        context.insert(record)
        try context.save()
        try StoreActions.setActive(false, customer: customer, context: context)
        let snapshot = DailySnapshot.make(customers: [customer], pets: [pet], records: [record], reminders: [])
        XCTAssertEqual(snapshot.activeCustomerCount, 0)
        XCTAssertEqual(snapshot.activePetCount, 0)
        XCTAssertTrue(snapshot.today.isEmpty)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Pet>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<CareRecord>()), 1)
        try StoreActions.setActive(true, customer: customer, context: context)
        XCTAssertTrue(pet.isVisible)
        XCTAssertEqual(pet.careRecords.count, 1)
    }

    func testDailyDateBoundariesAndRemindersAreDistinctFromCompletedCare() throws {
        let context = try container().mainContext
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 14, hour: 12))!
        let start = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: start)!
        let customer = Customer(name: "Elif")
        let pet = Pet(name: "Luna", species: "Köpek", customer: customer)
        let atStart = CareRecord(kind: "Tarama", performedAt: start, pet: pet)
        let atEnd = CareRecord(kind: "Tarama", performedAt: tomorrow, pet: pet)
        let next = CareReminder(kind: "Tarama", dueDate: tomorrow, pet: pet)
        let old = CareReminder(kind: "Tarama", dueDate: start.addingTimeInterval(-1), pet: pet)
        context.insert(customer); context.insert(pet)
        for record in [atStart, atEnd] { context.insert(record) }
        for reminder in [next, old] { context.insert(reminder) }
        try context.save()
        let snapshot = DailySnapshot.make(customers: [customer], pets: [pet], records: [atStart, atEnd], reminders: [next, old], now: now, calendar: calendar)
        XCTAssertEqual(snapshot.today.map(\.id), [atStart.id])
        XCTAssertEqual(snapshot.upcoming.map(\.id), [next.id])
        XCTAssertEqual(snapshot.overdue.map(\.id), [old.id])
    }

    func testInvalidNextCareDoesNotCreateRecord() throws {
        let context = try container().mainContext
        let customer = Customer(name: "Elif")
        let pet = Pet(name: "Luna", species: "Köpek", customer: customer)
        context.insert(customer); context.insert(pet); try context.save()
        let date = Date.now
        XCTAssertThrowsError(try StoreActions.addCare(kind: "Tarama", date: date, notes: "", nextDate: date.addingTimeInterval(-60), pet: pet, context: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<CareRecord>()), 0)
    }

    func testSeedDoesNotDuplicateRecordsOnSecondLaunch() throws {
        let context = try container().mainContext
        try DataBootstrap.seedIfNeeded(context: context)
        try DataBootstrap.seedIfNeeded(context: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<BusinessProfile>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Customer>()), 4)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Pet>()), 5)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<CareRecord>()), 4)
    }

    func testPersonalPetRequiresNoCustomerAndStaysOutOfBusinessDaily() throws {
        let context = try container().mainContext
        try DataBootstrap.seedIfNeeded(context: context)
        let owner = try StoreActions.personalProfile(context: context)
        XCTAssertEqual(try StoreActions.personalProfile(context: context).id, owner.id)
        var draft = PersonalPetInput()
        draft.name = "  Pera  "
        draft.weight = "4,25"
        try StoreActions.savePersonalPet(draft, owner: owner, context: context)
        let pets = try context.fetch(FetchDescriptor<Pet>())
        let pet = try XCTUnwrap(pets.first { $0.name == "Pera" })
        XCTAssertNil(pet.customer)
        XCTAssertTrue(pet.isPersonal)
        XCTAssertEqual(pet.weightKg, 4.25)
        try StoreActions.addCare(kind: "Tarama", date: .now, notes: "Kişisel bakım", nextDate: .now.addingTimeInterval(86400), pet: pet, context: context)
        let records = try context.fetch(FetchDescriptor<CareRecord>())
        let reminders = try context.fetch(FetchDescriptor<CareReminder>())
        let customers = try context.fetch(FetchDescriptor<Customer>())
        let business = DailySnapshot.make(customers: customers, pets: pets, records: records, reminders: reminders)
        XCTAssertEqual(business.activePetCount, 5)
        XCTAssertFalse(business.today.contains { $0.pet?.id == pet.id })
        let personal = PersonalSnapshot.make(owner: owner, pets: pets, records: records, reminders: reminders, supplies: [])
        XCTAssertEqual(personal.pets.map(\.id), [pet.id])
        XCTAssertEqual(personal.today.count, 1)
        XCTAssertEqual(personal.reminders.count, 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Customer>()), 4)
    }

    func testPersonalProfileEditIsDraftAndCannotClaimBusinessPet() throws {
        let context = try container().mainContext
        let owner = try StoreActions.personalProfile(context: context)
        var input = PersonalPetInput()
        input.name = "Pera"
        try StoreActions.savePersonalPet(input, owner: owner, context: context)
        let pet = try XCTUnwrap(try context.fetch(FetchDescriptor<Pet>()).first)
        var edit = PersonalPetInput(pet: pet)
        edit.name = "Pera Yeni"
        edit.weight = "-2"
        XCTAssertNotNil(edit.validationMessage)
        XCTAssertThrowsError(try StoreActions.savePersonalPet(edit, existing: pet, owner: owner, context: context))
        XCTAssertEqual(pet.name, "Pera")
        let customer = Customer(name: "Elif")
        let businessPet = Pet(name: "Luna", species: "Köpek", customer: customer)
        context.insert(customer); context.insert(businessPet); try context.save()
        edit.weight = "5"
        XCTAssertThrowsError(try StoreActions.savePersonalPet(edit, existing: businessPet, owner: owner, context: context))
        XCTAssertNil(businessPet.owner)
        XCTAssertEqual(businessPet.customer?.id, customer.id)
    }

    func testSupplyConsumptionPurchaseCountAndLowStock() throws {
        let context = try container().mainContext
        let owner = try StoreActions.personalProfile(context: context)
        let pet = Pet(name: "Pera", species: "Kedi", owner: owner)
        context.insert(pet); try context.save()
        var input = SupplyInput()
        input.name = "Kuru mama"
        input.stock = "2"
        input.threshold = "0,5"
        try StoreActions.addSupply(input, pet: pet, context: context)
        let item = try XCTUnwrap(try context.fetch(FetchDescriptor<SupplyItem>()).first)
        try StoreActions.recordSupply(item: item, kind: "Kullanım", amount: "1,75", date: .now, notes: "", context: context)
        XCTAssertEqual(item.stock, 0.25, accuracy: 0.0001)
        XCTAssertTrue(item.isLow)
        try StoreActions.recordSupply(item: item, kind: "Alım", amount: "3", date: .now, notes: "Yeni paket", context: context)
        XCTAssertEqual(item.stock, 3.25, accuracy: 0.0001)
        XCTAssertFalse(item.isLow)
        try StoreActions.recordSupply(item: item, kind: "Sayım", amount: "0", date: .now, notes: "Bitti", context: context)
        XCTAssertEqual(item.stock, 0)
        XCTAssertEqual(item.entries.count, 4)
        let snapshot = PersonalSnapshot.make(owner: owner, pets: [pet], records: [], reminders: [], supplies: [item])
        XCTAssertEqual(snapshot.lowSupplies.map(\.id), [item.id])
    }

    func testInvalidSupplyNeverChangesStockOrAddsHistory() throws {
        let context = try container().mainContext
        let owner = try StoreActions.personalProfile(context: context)
        let pet = Pet(name: "Pera", species: "Kedi", owner: owner)
        context.insert(pet)
        let item = SupplyItem(category: "Kum", name: "Topaklanan kum", stock: 5, unit: "L", lowThreshold: 1, pet: pet)
        context.insert(item); try context.save()
        for amount in ["6", "-1", "NaN", "1,2,3", ""] {
            XCTAssertThrowsError(try StoreActions.recordSupply(item: item, kind: "Kullanım", amount: amount, date: .now, notes: "", context: context))
        }
        XCTAssertThrowsError(try StoreActions.recordSupply(item: item, kind: "Alım", amount: "2", date: .now.addingTimeInterval(600), notes: "", context: context))
        XCTAssertEqual(item.stock, 5)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SupplyEntry>()), 0)
        var input = SupplyInput()
        input.category = .litter
        input.name = "Kum"
        input.stock = "5"
        input.threshold = "1"
        input.unit = "g"
        XCTAssertThrowsError(try StoreActions.addSupply(input, pet: pet, context: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<SupplyItem>()), 1)
    }

    func testPersonalCareCompletesDueReminderAndPreservesFutureAndBusinessReminders() throws {
        let context = try container().mainContext
        let owner = try StoreActions.personalProfile(context: context)
        let pet = Pet(name: "Pera", species: "Kedi", owner: owner)
        let otherOwner = PersonalProfile(name: "Diğer alan")
        let otherPet = Pet(name: "Başka hayvan", species: "Kedi", owner: otherOwner)
        context.insert(otherOwner); context.insert(pet); context.insert(otherPet)
        let past = CareReminder(kind: "Tarama", dueDate: .now.addingTimeInterval(-86400), pet: pet)
        let future = CareReminder(kind: "Tarama", dueDate: .now.addingTimeInterval(86400), pet: pet)
        let other = CareReminder(kind: "Tarama", dueDate: .now, pet: otherPet)
        for reminder in [past, future, other] { context.insert(reminder) }
        try context.save()
        try StoreActions.addCare(kind: "Tarama", date: .now, notes: "", nextDate: nil, pet: pet, context: context)
        XCTAssertTrue(past.isCompleted)
        XCTAssertFalse(future.isCompleted)
        XCTAssertFalse(other.isCompleted)
        let snapshot = PersonalSnapshot.make(owner: owner, pets: [pet, otherPet], records: pet.careRecords,
                                             reminders: [past, future, other], supplies: [])
        XCTAssertEqual(snapshot.reminders.map(\.id), [future.id])
    }

    func testAccountFormRejectsInvalidEmailAndMismatchedSignupPasswords() {
        var input = AccountInput()
        input.email = "gecersiz"
        input.password = "12345678"
        input.confirmation = "12345678"
        XCTAssertNotNil(input.validationMessage(for: .register))
        input.email = "  sahip@example.test  "
        XCTAssertEqual(input.cleanEmail, "sahip@example.test")
        XCTAssertNil(input.validationMessage(for: .register))
        input.confirmation = "farkli123"
        XCTAssertNotNil(input.validationMessage(for: .register))
        input.password = "123"
        input.confirmation = "123"
        XCTAssertNotNil(input.validationMessage(for: .register))
        XCTAssertNil(input.validationMessage(for: .login))
    }

    func testAccountPathsCannotEscapeAndPreferencesAreIsolated() {
        let base = URL(filePath: "/tmp/petcare-account-test", directoryHint: .isDirectory)
        let path = AccountStore.directory(for: "../../other", base: base)
        XCTAssertTrue(path.path.hasPrefix(base.path + "/PetCareAccounts/"))
        XCTAssertEqual(path.lastPathComponent.count, 64)
        XCTAssertEqual(AccountStore.key(for: "alice"), AccountStore.key(for: "alice"))
        XCTAssertNotEqual(AccountStore.key(for: "alice"), AccountStore.key(for: "bob"))
        XCTAssertNotEqual(AccountStore.preferenceSuite(for: "alice"), AccountStore.preferenceSuite(for: "bob"))
        XCTAssertNotEqual(AccountStore.preferenceSuite(for: "alice", isEmulator: true), AccountStore.preferenceSuite(for: "alice", isEmulator: false))
    }

    func testErasingOneAccountPreservesAnotherAccountRecords() throws {
        let base = URL.temporaryDirectory.appending(path: "PetCareAccountTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        let alice = try AccountStore.makeContainer(uid: "alice", base: base)
        let bob = try AccountStore.makeContainer(uid: "bob", base: base)
        retainedContainers += [alice, bob]
        let firstOwner = try StoreActions.personalProfile(context: alice.mainContext)
        let secondOwner = try StoreActions.personalProfile(context: bob.mainContext)
        var input = PersonalPetInput()
        input.name = "Atlas"
        try StoreActions.savePersonalPet(input, owner: firstOwner, context: alice.mainContext)
        XCTAssertEqual(try bob.mainContext.fetchCount(FetchDescriptor<Pet>()), 0)
        input.name = "Pera"
        try StoreActions.savePersonalPet(input, owner: secondOwner, context: bob.mainContext)
        try AccountStore.eraseRecords(in: alice)
        let freshAlice = ModelContext(alice)
        XCTAssertEqual(try freshAlice.fetchCount(FetchDescriptor<Pet>()), 0)
        XCTAssertEqual(try freshAlice.fetchCount(FetchDescriptor<PersonalProfile>()), 0)
        XCTAssertEqual(try bob.mainContext.fetch(FetchDescriptor<Pet>()).map(\.name), ["Pera"])
    }
}
