import SwiftUI
import UIKit

enum Palette {
    static let green = adaptive(0x173F35, 0xA8CFBD)
    static let button = adaptive(0x173F35, 0x245442)
    static let ink = adaptive(0x202B29, 0xECF3ED)
    static let muted = adaptive(0x737D79, 0xA8B8AE)
    static let canvas = adaptive(0xFFFFFF, 0x101916)
    static let surface = adaptive(0xFFFFFF, 0x17231E)
    static let field = adaptive(0xF3F5F1, 0x1C2B25)
    static let border = adaptive(0xE7EBE7, 0x31463C)
    static let sage = adaptive(0xEDF1EB, 0x24392F)
    static let tab = adaptive(0xFCFDFB, 0x121F19)

    private static func adaptive(_ light: UInt, _ dark: UInt) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 255) / 255,
                           green: CGFloat((hex >> 8) & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        })
    }
}

enum Typography {
    enum Weight: String { case regular = "Regular", medium = "Medium", semibold = "SemiBold", bold = "Bold" }
    static func font(_ size: CGFloat, _ weight: Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Barlow-\(weight.rawValue)", size: size, relativeTo: style)
    }
    static let title = font(36, .semibold, relativeTo: .largeTitle)
    static let largeTitle = font(34, .semibold, relativeTo: .largeTitle)
    static let detailTitle = font(24, .semibold, relativeTo: .title2)
    static let brand = font(21, .semibold, relativeTo: .title3)
    static let section = font(16, .semibold, relativeTo: .headline)
    static let headline = font(17, .medium, relativeTo: .headline)
    static let body = font(17)
    static let subheadline = font(15, relativeTo: .subheadline)
    static let subtitle = font(13, relativeTo: .subheadline)
    static let caption = font(12, relativeTo: .caption)
    static let button = font(18, .medium, relativeTo: .headline)
}

enum AppAppearance {
    static func configure() {
        let regular = UIFont(name: "Barlow-Regular", size: 11)
        let semibold = UIFont(name: "Barlow-SemiBold", size: 11)
        assert(regular != nil && semibold != nil, "Bundled Barlow fonts must be registered in Info.plist.")
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(Palette.tab)
        tab.shadowColor = UIColor(Palette.border)
        for item in [tab.stackedLayoutAppearance, tab.inlineLayoutAppearance, tab.compactInlineLayoutAppearance] {
            item.normal.iconColor = UIColor(Palette.muted)
            item.selected.iconColor = UIColor(Palette.green)
            item.normal.titleTextAttributes = [.font: regular ?? UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor(Palette.muted)]
            item.selected.titleTextAttributes = [.font: semibold ?? UIFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: UIColor(Palette.green)]
        }
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
        let navigation = UINavigationBarAppearance()
        navigation.configureWithOpaqueBackground()
        navigation.backgroundColor = UIColor(Palette.canvas)
        navigation.shadowColor = UIColor(Palette.border)
        navigation.titleTextAttributes = [.font: UIFont(name: "Barlow-SemiBold", size: 17) ?? UIFont.preferredFont(forTextStyle: .headline), .foregroundColor: UIColor(Palette.ink)]
        navigation.largeTitleTextAttributes = [.font: UIFont(name: "Barlow-SemiBold", size: 36) ?? UIFont.preferredFont(forTextStyle: .largeTitle), .foregroundColor: UIColor(Palette.green)]
        UINavigationBar.appearance().standardAppearance = navigation
        UINavigationBar.appearance().scrollEdgeAppearance = navigation
        UINavigationBar.appearance().compactAppearance = navigation
        UISegmentedControl.appearance().selectedSegmentTintColor = UIColor(Palette.button)
        UISegmentedControl.appearance().setTitleTextAttributes([
            .font: UIFont(name: "Barlow-Regular", size: 16) ?? UIFont.preferredFont(forTextStyle: .body),
            .foregroundColor: UIColor(Palette.ink)
        ], for: .normal)
        UISegmentedControl.appearance().setTitleTextAttributes([
            .font: UIFont(name: "Barlow-Medium", size: 16) ?? UIFont.preferredFont(forTextStyle: .body),
            .foregroundColor: UIColor.white
        ], for: .selected)
    }
}

struct BrandMark: View {
    @ScaledMetric(relativeTo: .title3) private var wordmarkWidth = 85
    @ScaledMetric(relativeTo: .body) private var iconScale = 1
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        HStack(spacing: 13) {
            Text("PetCare").font(Typography.brand).frame(width: wordmarkWidth, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                HStack(spacing: 3) {
                    Image("BrandDog").resizable().scaledToFit().frame(width: 24 * iconScale, height: 24 * iconScale)
                    Image("BrandCat").resizable().scaledToFit().frame(width: 21 * iconScale, height: 21 * iconScale)
                }.accessibilityHidden(true)
            }
        }.foregroundStyle(Palette.green).accessibilityElement(children: .combine)
    }
}

enum AnimalIconRole { case avatar, inline }

struct AnimalIcon: View {
    let species: String
    var role: AnimalIconRole = .avatar
    var size: CGFloat = 25
    var body: some View {
        Group {
            if species == "Kedi" || species == "Köpek" {
                Image((role == .avatar ? "Avatar" : "Inline") + (species == "Kedi" ? "Cat" : "Dog"))
                    .resizable().scaledToFit()
            } else {
                Image(systemName: "pawprint").resizable().scaledToFit()
            }
        }.frame(width: size, height: size).foregroundStyle(Palette.green).accessibilityHidden(true)
    }
}

struct PetAvatar: View {
    let pet: Pet
    var size: CGFloat = 43
    @ScaledMetric(relativeTo: .body) private var scale = 1
    var body: some View {
        AnimalIcon(species: pet.species, size: size * scale * 25 / 43)
            .frame(width: size * scale, height: size * scale)
            .background(Palette.sage, in: Circle()).accessibilityHidden(true)
    }
}

struct CustomerAvatar: View {
    let customer: Customer
    @ScaledMetric(relativeTo: .body) private var size = 51
    var body: some View {
        Text(customer.initials).font(Typography.font(19, .medium, relativeTo: .headline))
            .foregroundStyle(Palette.green).frame(width: size, height: size)
            .background(Palette.sage, in: Circle()).accessibilityHidden(true)
    }
}

struct CareRow: View {
    let record: CareRecord
    var showsPet = true
    var body: some View {
        HStack(spacing: 15) {
            if showsPet, let pet = record.pet { PetAvatar(pet: pet) }
            VStack(alignment: .leading, spacing: 4) {
                Text(showsPet ? record.pet?.name ?? "Hayvan" : record.kind)
                    .font(Typography.headline).foregroundStyle(Palette.ink)
                Text(showsPet ? record.kind : record.notes.isEmpty ? "Bakım kaydı" : record.notes)
                    .font(Typography.subtitle).foregroundStyle(Palette.muted).fixedSize(horizontal: false, vertical: true)
                if !showsPet {
                    Text(record.performedAt, format: .dateTime.day().month(.wide).year())
                        .font(Typography.caption).foregroundStyle(Palette.muted)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if showsPet {
                Image("CareCheck").renderingMode(.template).foregroundStyle(.white)
                    .frame(width: 25, height: 25).background(Palette.button, in: Circle())
                    .accessibilityLabel("Tamamlandı")
            }
        }.frame(minHeight: 43).accessibilityElement(children: .combine)
    }
}

struct EmptyCard: View {
    let title: String
    let message: String
    let symbol: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Palette.green).accessibilityHidden(true)
            Text(title).font(Typography.headline).foregroundStyle(Palette.ink)
            Text(message).font(Typography.subtitle).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(16)
    }
}

struct PetCarePrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(Typography.button).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 16)
            .background(Palette.button, in: RoundedRectangle(cornerRadius: 12))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
    }
}

struct SaveError: Identifiable {
    let id = UUID()
    let message: String
    init(_ error: Error) {
        message = (error as? InputError)?.message ?? "Kayıt kaydedilemedi. Lütfen tekrar deneyin."
    }
}

extension View {
    func petCareCard() -> some View {
        background(Palette.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Palette.border, lineWidth: 1) }
    }
    @ViewBuilder
    func rootNavigationChromeHidden() -> some View {
        if #available(iOS 18.0, *) { toolbarVisibility(.hidden, for: .navigationBar) }
        else { toolbar(.hidden, for: .navigationBar) }
    }
    @ViewBuilder
    func detailNavigationChromeVisible() -> some View {
        if #available(iOS 18.0, *) { toolbarVisibility(.visible, for: .navigationBar) }
        else { toolbar(.visible, for: .navigationBar) }
    }
    func saveErrorAlert(_ error: Binding<SaveError?>) -> some View {
        alert("Kaydedilemedi", isPresented: Binding(get: { error.wrappedValue != nil }, set: { if !$0 { error.wrappedValue = nil } })) {
            Button("Tamam", role: .cancel) { error.wrappedValue = nil }
        } message: { Text(error.wrappedValue?.message ?? "") }
    }
}
