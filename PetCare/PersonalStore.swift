import Foundation
import SwiftData

enum AppPreferences {
    static let testSuite = "com.petcare.nativeexample.ui-tests"
    static var defaults: UserDefaults {
        ProcessInfo.processInfo.arguments.contains("--ui-testing") ? UserDefaults(suiteName: testSuite)! : .standard
    }
}

enum WorkspaceMode: String { case personal, business }

struct PersonalPetInput {
    var name = ""
    var species = "Kedi"
    var breed = ""
    var notes = ""
    var hasBirthDate = false
    var birthDate = Date.now
    var sex = "Belirtilmedi"
    var weight = ""

    init(pet: Pet? = nil) {
        guard let pet else { return }
        name = pet.name
        species = pet.species
        breed = pet.breed
        notes = pet.notes
        hasBirthDate = pet.birthDate != nil
        birthDate = pet.birthDate ?? .now
        sex = pet.sex ?? "Belirtilmedi"
        weight = pet.weightKg.map { String($0).replacingOccurrences(of: ".", with: ",") } ?? ""
    }

    var validationMessage: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Hayvanınızın adını yazın." }
        if hasBirthDate && birthDate > .now { return "Doğum tarihi gelecekte olamaz." }
        if !weight.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           (Quantity.parse(weight) ?? 0) <= 0 { return "Kiloyu sıfırdan büyük bir sayı olarak yazın." }
        return nil
    }
}

enum Quantity {
    static func parse(_ text: String) -> Double? {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard !clean.isEmpty, clean.allSatisfy({ "0123456789.".contains($0) }),
              let value = Double(clean), value.isFinite, value >= 0 else { return nil }
        return value
    }
    static func text(_ value: Double) -> String {
        value.formatted(.number.locale(Locale(identifier: "tr_TR")).precision(.fractionLength(0...3)))
    }
}

enum SupplyCategory: String, CaseIterable {
    case food = "Mama", litter = "Kum"
    var units: [String] { self == .food ? ["kg", "g", "adet"] : ["L", "kg"] }
}

struct SupplyInput {
    var category: SupplyCategory = .food
    var name = ""
    var stock = ""
    var unit = "kg"
    var threshold = ""

    var validationMessage: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Ürün adını veya markasını yazın." }
        guard Quantity.parse(stock) != nil, Quantity.parse(threshold) != nil else {
            return "Miktar ve alt sınırı sıfır veya daha büyük sayılarla yazın."
        }
        if !category.units.contains(unit) { return "Ürüne uygun bir birim seçin." }
        return nil
    }
}

struct PersonalSnapshot {
    let pets: [Pet]
    let reminders: [CareReminder]
    let today: [CareRecord]
    let lowSupplies: [SupplyItem]

    static func make(owner: PersonalProfile, pets: [Pet], records: [CareRecord], reminders: [CareReminder],
                     supplies: [SupplyItem], now: Date = .now, calendar: Calendar = .current) -> PersonalSnapshot {
        let visible = pets.filter { $0.isPersonal && $0.isActive && $0.owner?.id == owner.id }
        let ids = Set(visible.map(\.id))
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: start)!
        return PersonalSnapshot(
            pets: visible,
            reminders: reminders.filter { !$0.isCompleted && $0.pet.map { ids.contains($0.id) } == true }
                .sorted { $0.dueDate < $1.dueDate },
            today: records.filter { $0.pet.map { ids.contains($0.id) } == true && $0.performedAt >= start && $0.performedAt < end }
                .sorted { $0.performedAt > $1.performedAt },
            lowSupplies: supplies.filter { $0.pet.map { ids.contains($0.id) } == true && $0.isLow }
                .sorted { $0.name < $1.name }
        )
    }
}

@MainActor
extension StoreActions {
    static func personalProfile(context: ModelContext) throws -> PersonalProfile {
        if let existing = try context.fetch(FetchDescriptor<PersonalProfile>(sortBy: [SortDescriptor(\.createdAt)])).first {
            return existing
        }
        let profile = PersonalProfile()
        context.insert(profile)
        try save(context)
        return profile
    }

    static func savePersonalPet(_ input: PersonalPetInput, existing: Pet? = nil, owner: PersonalProfile,
                                context: ModelContext) throws {
        if let message = input.validationMessage { throw InputError(message: message) }
        if let existing, !existing.isPersonal || existing.owner?.id != owner.id {
            throw InputError(message: "Bu hayvan kişisel alanınıza ait değil.")
        }
        let pet = existing ?? Pet(name: input.name, species: input.species, owner: owner)
        if existing == nil { context.insert(pet) }
        pet.name = input.name.trimmingCharacters(in: .whitespacesAndNewlines)
        pet.species = input.species
        pet.breed = input.breed.trimmingCharacters(in: .whitespacesAndNewlines)
        pet.notes = input.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        pet.birthDate = input.hasBirthDate ? input.birthDate : nil
        pet.sex = input.sex == "Belirtilmedi" ? nil : input.sex
        pet.weightKg = Quantity.parse(input.weight)
        try save(context)
    }

    static func addSupply(_ input: SupplyInput, pet: Pet, context: ModelContext) throws {
        if let message = input.validationMessage { throw InputError(message: message) }
        guard pet.isPersonal && pet.isActive else { throw InputError(message: "Kişisel alanınızdan bir hayvan seçin.") }
        let item = SupplyItem(category: input.category.rawValue,
                              name: input.name.trimmingCharacters(in: .whitespacesAndNewlines),
                              stock: Quantity.parse(input.stock)!, unit: input.unit,
                              lowThreshold: Quantity.parse(input.threshold)!, pet: pet)
        context.insert(item)
        context.insert(SupplyEntry(kind: "Başlangıç", amount: item.stock, performedAt: .now, item: item))
        try save(context)
    }

    static func recordSupply(item: SupplyItem, kind: String, amount: String, date: Date, notes: String,
                              context: ModelContext) throws {
        guard item.pet?.isPersonal == true, item.pet?.isActive == true,
              ["Alım", "Kullanım", "Sayım"].contains(kind), let value = Quantity.parse(amount),
              (kind == "Sayım" || value > 0),
              date <= .now else { throw InputError(message: "Geçerli bir miktar ve geçmiş ya da bugünkü tarihi yazın.") }
        guard kind != "Kullanım" || value <= item.stock else {
            throw InputError(message: "Kullanım miktarı eldeki \(Quantity.text(item.stock)) \(item.unit) miktarını aşamaz.")
        }
        let newStock = kind == "Sayım" ? value : kind == "Alım" ? item.stock + value : item.stock - value
        guard newStock.isFinite else { throw InputError(message: "Miktar çok büyük. Daha küçük bir değer yazın.") }
        item.stock = max(0, newStock)
        context.insert(SupplyEntry(kind: kind, amount: value, performedAt: date,
                                  notes: notes.trimmingCharacters(in: .whitespacesAndNewlines), item: item))
        try save(context)
    }
}
