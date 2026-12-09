import Foundation
import SwiftData

@Model
final class BusinessProfile {
    var id: UUID
    var name: String
    var createdAt: Date

    init(name: String) {
        id = UUID()
        self.name = name
        createdAt = .now
    }
}

@Model
final class Customer {
    @Attribute(.unique) var id: UUID
    var name: String
    var phone: String
    var notes: String
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date
    @Relationship(deleteRule: .deny, inverse: \Pet.customer)
    var pets: [Pet] = []

    init(name: String, phone: String = "", notes: String = "") {
        id = UUID()
        self.name = name
        self.phone = phone
        self.notes = notes
        isActive = true
        createdAt = .now
        updatedAt = .now
    }

    var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }
}

@Model
final class Pet {
    @Attribute(.unique) var id: UUID
    var name: String
    var species: String
    var breed: String
    var notes: String
    var isActive: Bool
    var createdAt: Date
    var customer: Customer?
    var owner: PersonalProfile?
    var birthDate: Date?
    var sex: String?
    var weightKg: Double?
    @Relationship(deleteRule: .deny, inverse: \SupplyItem.pet)
    var supplies: [SupplyItem] = []
    @Relationship(deleteRule: .deny, inverse: \CareRecord.pet)
    var careRecords: [CareRecord] = []
    @Relationship(deleteRule: .deny, inverse: \CareReminder.pet)
    var reminders: [CareReminder] = []

    init(name: String, species: String, breed: String = "", notes: String = "", customer: Customer? = nil,
         owner: PersonalProfile? = nil) {
        id = UUID()
        self.name = name
        self.species = species
        self.breed = breed
        self.notes = notes
        isActive = true
        createdAt = .now
        self.customer = customer
        self.owner = owner
    }

    var isVisible: Bool { isActive && customer?.isActive == true }
    var isPersonal: Bool { owner != nil && customer == nil }
    var canRecordCare: Bool { isVisible || (isPersonal && isActive) }
    var symbol: String { species == "Kedi" ? "cat.fill" : species == "Köpek" ? "dog.fill" : "pawprint.fill" }
    var subtitle: String { breed.isEmpty ? species : "\(species) · \(breed)" }
}

/// A local personal workspace, independent of Customer and BusinessProfile.
/// This is not an authenticated account; a server identity will be linked after service selection.
@Model
final class PersonalProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .deny, inverse: \Pet.owner)
    var pets: [Pet] = []

    init(name: String = "Kişisel alanım") {
        id = UUID()
        self.name = name
        createdAt = .now
    }
}

@Model
final class SupplyItem {
    @Attribute(.unique) var id: UUID
    var category: String
    var name: String
    var stock: Double
    var unit: String
    var lowThreshold: Double
    var pet: Pet?
    @Relationship(deleteRule: .deny, inverse: \SupplyEntry.item)
    var entries: [SupplyEntry] = []

    init(category: String, name: String, stock: Double, unit: String, lowThreshold: Double, pet: Pet) {
        id = UUID()
        self.category = category
        self.name = name
        self.stock = stock
        self.unit = unit
        self.lowThreshold = lowThreshold
        self.pet = pet
    }

    var isLow: Bool { stock <= lowThreshold }
    var symbol: String { category == "Mama" ? "bag" : "square.stack.3d.up" }
}

@Model
final class SupplyEntry {
    @Attribute(.unique) var id: UUID
    var kind: String
    var amount: Double
    var performedAt: Date
    var notes: String
    var item: SupplyItem?

    init(kind: String, amount: Double, performedAt: Date, notes: String = "", item: SupplyItem) {
        id = UUID()
        self.kind = kind
        self.amount = amount
        self.performedAt = performedAt
        self.notes = notes
        self.item = item
    }
}

@Model
final class CareRecord {
    @Attribute(.unique) var id: UUID
    var kind: String
    var performedAt: Date
    var notes: String
    var createdAt: Date
    var pet: Pet?

    init(kind: String, performedAt: Date, notes: String = "", pet: Pet) {
        id = UUID()
        self.kind = kind
        self.performedAt = performedAt
        self.notes = notes
        createdAt = .now
        self.pet = pet
    }
}

@Model
final class CareReminder {
    @Attribute(.unique) var id: UUID
    var kind: String
    var dueDate: Date
    var isCompleted: Bool
    var pet: Pet?

    init(kind: String, dueDate: Date, pet: Pet) {
        id = UUID()
        self.kind = kind
        self.dueDate = dueDate
        isCompleted = false
        self.pet = pet
    }
}
