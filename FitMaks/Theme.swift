import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case original = "original"
    case originalV2 = "original_v2"
    case cleanLight = "clean_light"
    case performanceDark = "performance_dark"
    case earthFuel = "earth_fuel"
    case iphoneGlass = "iphone_glass"
    case forge = "forge"
    case forgeCobalt = "forge_cobalt"
    case forgeEmerald = "forge_emerald"
    case forgeArc = "forge_arc"
    case forgeRose = "forge_rose"
    case neon = "neon"

    static let storageKey = "selectedThemeID"
    static let defaultID = AppTheme.originalV2.rawValue
    static let areAlternateThemesEnabled = true
    static let selectableThemes: [AppTheme] = [.original, .originalV2, .earthFuel, .neon, .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose]

    var id: String { rawValue }

    /// Forge is a style with several fires: the same steel, layout and heating rings, each variant in its own colours.
    static let forgeThemes: [AppTheme] = [.forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon]
    var isForge: Bool { AppTheme.forgeThemes.contains(self) }
    /// Neon: the Forge layout with one rule - colour means data. Five metric colours (calories, protein, steps,
    /// carbs, fat) stay the same everywhere and red means over; navigation, chips and cards are graphite and white.
    var isNeon: Bool { self == .neon }

    static func resolvedTheme(for storedID: String) -> AppTheme {
        guard areAlternateThemesEnabled else { return .original }

        switch storedID {
        case "neonPulse", "morningAir", "midnight", "dune":
            return .original
        case AppTheme.cleanLight.rawValue, AppTheme.performanceDark.rawValue:
            return .originalV2
        case AppTheme.iphoneGlass.rawValue:
            // Forge replaced iPhone Glass in the picker; people who had Glass get Forge.
            return .forge
        default:
            return AppTheme(rawValue: storedID) ?? .original
        }
    }

    static func normalizedSelectableID(for storedID: String) -> String {
        let theme = resolvedTheme(for: storedID)
        if selectableThemes.contains(theme) {
            return theme.rawValue
        }
        return AppTheme.originalV2.rawValue
    }

    static var current: AppTheme {
        let storedID = UserDefaults.standard.string(forKey: storageKey) ?? defaultID
        return resolvedTheme(for: storedID)
    }

    var palette: AppPalette {
        switch self {
        case .original:
            return AppPalette(
                name: "Original",
                subtitle: "High energy neon",
                description: "The current ShapeForge look: bright, sporty, very readable.",
                primary: Color(red: 173/255, green: 255/255, blue: 47/255),
                secondary: Color(red: 6/255, green: 156/255, blue: 232/255),
                action: Color(red: 1.0, green: 0.48, blue: 0.12),
                purple: Color(red: 0.8, green: 0.2, blue: 1.0),
                backgroundStart: Color(red: 7/255, green: 11/255, blue: 15/255),
                backgroundMid: Color(red: 30/255, green: 30/255, blue: 35/255),
                backgroundEnd: Color.black.opacity(0.96),
                surface: Color(red: 28/255, green: 31/255, blue: 37/255).opacity(0.84),
                elevated: Color(red: 10/255, green: 12/255, blue: 16/255).opacity(0.92),
                text: .white,
                muted: .gray,
                border: Color.white.opacity(0.08),
                accentText: .black,
                scrim: Color.black.opacity(0.55),
                preferredScheme: .dark,
                carbs: Color(.displayP3, red: 0.9407, green: 0.1719, blue: 0.5963),
                fat: Color(.displayP3, red: 0.7961, green: 0.7948, blue: 0.9947)
            )
        case .originalV2:
            return AppPalette(
                name: "Neon Core",
                subtitle: "Premium neon sport",
                description: "Same ShapeForge DNA, but more polished: richer depth, cleaner glow, more premium contrast.",
                primary: Color(red: 190/255, green: 255/255, blue: 70/255),
                secondary: Color(red: 48/255, green: 191/255, blue: 255/255),
                action: Color(red: 255/255, green: 148/255, blue: 52/255),
                purple: Color(red: 201/255, green: 115/255, blue: 255/255),
                backgroundStart: Color(red: 6/255, green: 14/255, blue: 18/255),
                backgroundMid: Color(red: 14/255, green: 24/255, blue: 33/255),
                backgroundEnd: Color(red: 2/255, green: 5/255, blue: 9/255),
                surface: Color(red: 18/255, green: 39/255, blue: 48/255).opacity(0.88),
                elevated: Color(red: 7/255, green: 16/255, blue: 22/255).opacity(0.94),
                text: Color(red: 244/255, green: 247/255, blue: 249/255),
                muted: Color(red: 154/255, green: 171/255, blue: 178/255),
                border: Color(red: 86/255, green: 217/255, blue: 255/255).opacity(0.18),
                accentText: Color(red: 7/255, green: 12/255, blue: 14/255),
                scrim: Color.black.opacity(0.58),
                preferredScheme: .dark,
                carbs: Color(.displayP3, red: 0.9279, green: 0.1714, blue: 0.6518),
                fat: Color(.displayP3, red: 0.5305, green: 0.4854, blue: 0.9665)
            )
        case .cleanLight:
            return AppPalette(
                name: "Verdant Studio",
                subtitle: "Sage, slate, sea-glass",
                description: "A calmer green theme built on graphite, eucalyptus and sea-glass, not neon spinach.",
                primary: Color(red: 168/255, green: 198/255, blue: 122/255),
                secondary: Color(red: 112/255, green: 178/255, blue: 182/255),
                action: Color(red: 223/255, green: 148/255, blue: 104/255),
                purple: Color(red: 136/255, green: 133/255, blue: 162/255),
                backgroundStart: Color(red: 8/255, green: 13/255, blue: 16/255),
                backgroundMid: Color(red: 16/255, green: 23/255, blue: 26/255),
                backgroundEnd: Color(red: 5/255, green: 8/255, blue: 10/255),
                surface: Color(red: 28/255, green: 36/255, blue: 37/255).opacity(0.91),
                elevated: Color(red: 12/255, green: 17/255, blue: 19/255).opacity(0.97),
                text: Color(red: 241/255, green: 245/255, blue: 241/255),
                muted: Color(red: 160/255, green: 170/255, blue: 165/255),
                border: Color(red: 124/255, green: 166/255, blue: 160/255).opacity(0.22),
                accentText: Color(red: 10/255, green: 14/255, blue: 15/255),
                scrim: Color.black.opacity(0.58),
                preferredScheme: .dark
            )
        case .performanceDark:
            return AppPalette(
                name: "Gilded Night",
                subtitle: "Ink, brass, midnight blue",
                description: "A dark premium theme with smoked navy surfaces and brass accents used like jewelry, not paint.",
                primary: Color(red: 214/255, green: 184/255, blue: 116/255),
                secondary: Color(red: 121/255, green: 145/255, blue: 182/255),
                action: Color(red: 183/255, green: 116/255, blue: 84/255),
                purple: Color(red: 124/255, green: 117/255, blue: 145/255),
                backgroundStart: Color(red: 6/255, green: 9/255, blue: 14/255),
                backgroundMid: Color(red: 15/255, green: 18/255, blue: 26/255),
                backgroundEnd: Color(red: 5/255, green: 6/255, blue: 10/255),
                surface: Color(red: 27/255, green: 29/255, blue: 38/255).opacity(0.91),
                elevated: Color(red: 12/255, green: 14/255, blue: 20/255).opacity(0.97),
                text: Color(red: 245/255, green: 237/255, blue: 223/255),
                muted: Color(red: 173/255, green: 163/255, blue: 146/255),
                border: Color(red: 177/255, green: 155/255, blue: 110/255).opacity(0.20),
                accentText: Color(red: 17/255, green: 13/255, blue: 10/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark
            )
        case .earthFuel:
            return AppPalette(
                name: "Pastel Day",
                subtitle: "Warm & quiet",
                description: "Sage, dusty rose, and oatmeal. Calm enough for a yoga studio, readable enough for a gym.",
                primary: Color(red: 126/255, green: 156/255, blue: 120/255),
                secondary: Color(red: 132/255, green: 146/255, blue: 172/255),
                action: Color(red: 192/255, green: 136/255, blue: 112/255),
                purple: Color(red: 168/255, green: 132/255, blue: 152/255),
                backgroundStart: Color(red: 240/255, green: 236/255, blue: 230/255),
                backgroundMid: Color(red: 236/255, green: 233/255, blue: 226/255),
                backgroundEnd: Color(red: 234/255, green: 230/255, blue: 224/255),
                surface: Color(red: 252/255, green: 249/255, blue: 244/255).opacity(0.94),
                elevated: Color(red: 254/255, green: 252/255, blue: 248/255).opacity(0.97),
                text: Color(red: 52/255, green: 42/255, blue: 38/255),
                muted: Color(red: 132/255, green: 118/255, blue: 110/255),
                border: Color(red: 168/255, green: 152/255, blue: 138/255).opacity(0.30),
                accentText: .white,
                scrim: Color.black.opacity(0.30),
                preferredScheme: .light,
                carbs: Color(.displayP3, red: 0.5512, green: 0.5034, blue: 0.3049),
                fat: Color(.displayP3, red: 0.4712, green: 0.3563, blue: 0.5142)
            )
        case .forge:
            // Every colour is one steel takes on at the forge (design-1.4/forge/palette.py, OKLCH):
            // blackened-steel neutrals share one cold hue; heat colours carry energy and the main action,
            // data colours are in Display P3 (iPhone screens), more saturated than sRGB allows: design-1.4/forge/palette_p3.py.
            // temper colours and copper patina the rest. Pairs that meet on a screen stay apart for colour-blind eyes.
            return AppPalette(
                name: "Forge",
                subtitle: "Steel & fire",
                description: "Blackened steel and metal glowing hot. Every color is one steel takes on at the forge, and the rings heat up as they fill.",
                primary: Color(.displayP3, red: 0.9895, green: 0.6041, blue: 0.1872),
                secondary: Color(.displayP3, red: 0.5537, green: 0.7461, blue: 0.9921),
                action: Color(.displayP3, red: 0.3676, green: 0.9210, blue: 0.7520),
                purple: Color(.displayP3, red: 0.6490, green: 0.4315, blue: 0.9165),
                backgroundStart: Color(red: 16/255, green: 20/255, blue: 25/255),
                backgroundMid: Color(red: 10/255, green: 14/255, blue: 17/255),
                backgroundEnd: Color(red: 4/255, green: 5/255, blue: 7/255),
                surface: Color(red: 31/255, green: 35/255, blue: 41/255).opacity(0.92),
                elevated: Color(red: 18/255, green: 21/255, blue: 25/255).opacity(0.96),
                text: Color(red: 240/255, green: 244/255, blue: 247/255),
                muted: Color(red: 166/255, green: 173/255, blue: 181/255),
                border: Color(red: 211/255, green: 216/255, blue: 222/255).opacity(0.13),
                accentText: Color(red: 26/255, green: 16/255, blue: 11/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9809, green: 0.9250, blue: 0.4649),
                danger: Color(.displayP3, red: 0.9258, green: 0.2985, blue: 0.3692),
                warm: Color(.displayP3, red: 0.9895, green: 0.6041, blue: 0.1872),
                info: Color(.displayP3, red: 0.5537, green: 0.7461, blue: 0.9921),
                carbs: Color(.displayP3, red: 0.9131, green: 0.1714, blue: 0.7074),
                fat: Color(.displayP3, red: 0.5305, green: 0.4854, blue: 0.9665)
            )
        case .forgeCobalt:
            // Forge in another fire; colours from design-1.4/forge/variants2.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Cobalt",
                subtitle: "Blue flame, amber sparks",
                description: "A gas forge: the flame burns from deep indigo through electric blue to ice, and amber sparks fly off the metal.",
                primary: Color(.displayP3, red: 0.3487, green: 0.5682, blue: 0.9878),
                secondary: Color(.displayP3, red: 0.9936, green: 0.6829, blue: 0.4092),
                action: Color(.displayP3, red: 0.2235, green: 0.8991, blue: 0.7898),
                purple: Color(.displayP3, red: 0.9740, green: 0.2704, blue: 0.6985),
                backgroundStart: Color(red: 15/255, green: 20/255, blue: 25/255),
                backgroundMid: Color(red: 10/255, green: 14/255, blue: 17/255),
                backgroundEnd: Color(red: 3/255, green: 5/255, blue: 7/255),
                surface: Color(red: 30/255, green: 36/255, blue: 40/255).opacity(0.92),
                elevated: Color(red: 17/255, green: 21/255, blue: 25/255).opacity(0.96),
                text: Color(red: 240/255, green: 244/255, blue: 247/255),
                muted: Color(red: 165/255, green: 173/255, blue: 181/255),
                border: Color(red: 210/255, green: 216/255, blue: 222/255).opacity(0.13),
                accentText: Color(red: 13/255, green: 19/255, blue: 28/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9502, green: 0.9505, blue: 0.2335),
                danger: Color(.displayP3, red: 0.9713, green: 0.2797, blue: 0.2289),
                warm: Color(.displayP3, red: 0.4061, green: 0.8760, blue: 0.9939),
                info: Color(.displayP3, red: 0.9936, green: 0.6829, blue: 0.4092),
                carbs: Color(.displayP3, red: 0.9519, green: 0.1727, blue: 0.5408),
                fat: Color(.displayP3, red: 0.9452, green: 0.8123, blue: 0.2057)
            )
        case .forgeEmerald:
            // Forge in another fire; colours from design-1.4/forge/variants2.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Emerald",
                subtitle: "Aurora over steel",
                description: "Northern lights on dark steel: the fire runs from deep blue through teal and emerald to lime, with a magenta spark against it.",
                primary: Color(.displayP3, red: 0.2069, green: 0.8633, blue: 0.5462),
                secondary: Color(.displayP3, red: 0.9740, green: 0.2314, blue: 0.7598),
                action: Color(.displayP3, red: 0.3682, green: 0.8476, blue: 0.9876),
                purple: Color(.displayP3, red: 0.6081, green: 0.5309, blue: 0.9889),
                backgroundStart: Color(red: 19/255, green: 19/255, blue: 25/255),
                backgroundMid: Color(red: 13/255, green: 13/255, blue: 17/255),
                backgroundEnd: Color(red: 5/255, green: 5/255, blue: 7/255),
                surface: Color(red: 34/255, green: 34/255, blue: 41/255).opacity(0.92),
                elevated: Color(red: 20/255, green: 20/255, blue: 25/255).opacity(0.96),
                text: Color(red: 243/255, green: 243/255, blue: 247/255),
                muted: Color(red: 171/255, green: 171/255, blue: 181/255),
                border: Color(red: 214/255, green: 215/255, blue: 222/255).opacity(0.13),
                accentText: Color(red: 11/255, green: 21/255, blue: 16/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9625, green: 0.8848, blue: 0.2214),
                danger: Color(.displayP3, red: 0.9720, green: 0.3210, blue: 0.2325),
                warm: Color(.displayP3, red: 0.8221, green: 0.9653, blue: 0.2269),
                info: Color(.displayP3, red: 0.9740, green: 0.2314, blue: 0.7598),
                carbs: Color(.displayP3, red: 0.9826, green: 0.7033, blue: 0.1966),
                fat: Color(.displayP3, red: 0.6081, green: 0.5377, blue: 0.9704)
            )
        case .neon:
            // design-1.6/neon.py: data colours found by a grid search (contrast and colour-blind separation), Display P3
            return AppPalette(
                name: "Neon",
                subtitle: "Colour means data",
                description: "Graphite and white, with five neon colours that always mean the same thing: lime calories, pink protein, blue steps, amber carbs, violet fat.",
                primary: Color(.displayP3, red: 0.7785, green: 0.9626, blue: 0.2233),
                secondary: Color(.displayP3, red: 0.9914, green: 0.3976, blue: 0.7388),
                action: Color(.displayP3, red: 0.4533, green: 0.7172, blue: 0.9910),
                purple: Color(.displayP3, red: 0.5930, green: 0.4487, blue: 0.9666),
                backgroundStart: Color(red: 11/255, green: 12/255, blue: 15/255),
                backgroundMid: Color(red: 9/255, green: 10/255, blue: 13/255),
                backgroundEnd: Color(red: 7/255, green: 8/255, blue: 10/255),
                surface: Color(red: 26/255, green: 28/255, blue: 33/255).opacity(0.96),
                elevated: Color(red: 19/255, green: 21/255, blue: 25/255).opacity(0.98),
                text: Color(red: 246/255, green: 247/255, blue: 249/255),
                muted: Color(red: 161/255, green: 165/255, blue: 172/255),
                border: Color.white.opacity(0.09),
                accentText: Color(red: 10/255, green: 12/255, blue: 6/255),
                scrim: Color.black.opacity(0.62),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9895, green: 0.6041, blue: 0.1872),
                danger: Color(.displayP3, red: 0.9047, green: 0.2444, blue: 0.1185),
                warm: Color(.displayP3, red: 0.7785, green: 0.9626, blue: 0.2233),
                info: Color(.displayP3, red: 0.4533, green: 0.7172, blue: 0.9910),
                carbs: Color(.displayP3, red: 0.9895, green: 0.6041, blue: 0.1872),
                fat: Color(.displayP3, red: 0.5930, green: 0.4487, blue: 0.9666)
            )
        case .forgeArc:
            // Forge in another fire; colours from design-1.4/forge/variants2.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Arc",
                subtitle: "Neon arc, cyan spark",
                description: "The light of an electric arc: indigo through violet to hot pink, with an electric cyan spark beside it.",
                primary: Color(.displayP3, red: 0.6439, green: 0.4008, blue: 0.9875),
                secondary: Color(.displayP3, red: 0.3858, green: 0.8805, blue: 0.9891),
                action: Color(.displayP3, red: 0.4187, green: 0.9892, blue: 0.6786),
                purple: Color(.displayP3, red: 0.9740, green: 0.2704, blue: 0.6985),
                backgroundStart: Color(red: 16/255, green: 20/255, blue: 25/255),
                backgroundMid: Color(red: 10/255, green: 14/255, blue: 18/255),
                backgroundEnd: Color(red: 4/255, green: 5/255, blue: 7/255),
                surface: Color(red: 31/255, green: 35/255, blue: 41/255).opacity(0.92),
                elevated: Color(red: 18/255, green: 21/255, blue: 25/255).opacity(0.96),
                text: Color(red: 241/255, green: 244/255, blue: 247/255),
                muted: Color(red: 167/255, green: 173/255, blue: 181/255),
                border: Color(red: 211/255, green: 216/255, blue: 222/255).opacity(0.13),
                accentText: Color(red: 20/255, green: 17/255, blue: 26/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9625, green: 0.8848, blue: 0.2214),
                danger: Color(.displayP3, red: 0.9713, green: 0.2732, blue: 0.2717),
                warm: Color(.displayP3, red: 0.9770, green: 0.4184, blue: 0.7354),
                info: Color(.displayP3, red: 0.3858, green: 0.8805, blue: 0.9891),
                carbs: Color(.displayP3, red: 0.9826, green: 0.7033, blue: 0.1966),
                fat: Color(.displayP3, red: 0.9279, green: 0.1714, blue: 0.6518)
            )
        case .forgeRose:
            // Forge in another fire; colours from design-1.4/forge/variants2.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Rose",
                subtitle: "Sunset heat, turquoise spark",
                description: "Metal at sunset: plum through hot pink and coral to gold, with a turquoise spark against it.",
                primary: Color(.displayP3, red: 0.9732, green: 0.2593, blue: 0.6209),
                secondary: Color(.displayP3, red: 0.2305, green: 0.9058, blue: 0.9584),
                action: Color(.displayP3, red: 0.4343, green: 0.5272, blue: 0.9687),
                purple: Color(.displayP3, red: 0.5847, green: 0.4956, blue: 0.9882),
                backgroundStart: Color(red: 14/255, green: 21/255, blue: 23/255),
                backgroundMid: Color(red: 8/255, green: 14/255, blue: 16/255),
                backgroundEnd: Color(red: 3/255, green: 6/255, blue: 6/255),
                surface: Color(red: 28/255, green: 36/255, blue: 38/255).opacity(0.92),
                elevated: Color(red: 16/255, green: 22/255, blue: 24/255).opacity(0.96),
                text: Color(red: 239/255, green: 244/255, blue: 246/255),
                muted: Color(red: 163/255, green: 175/255, blue: 178/255),
                border: Color(red: 208/255, green: 217/255, blue: 220/255).opacity(0.13),
                accentText: Color(red: 26/255, green: 15/255, blue: 19/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9895, green: 0.8662, blue: 0.3359),
                danger: Color(.displayP3, red: 0.9469, green: 0.3327, blue: 0.1327),
                warm: Color(.displayP3, red: 0.9930, green: 0.6319, blue: 0.4447),
                info: Color(.displayP3, red: 0.2305, green: 0.9058, blue: 0.9584),
                carbs: Color(.displayP3, red: 0.9950, green: 0.7480, blue: 0.6473),
                fat: Color(.displayP3, red: 0.6315, green: 0.8690, blue: 0.1933)
            )
        case .iphoneGlass:
            return AppPalette(
                name: "iPhone Glass",
                subtitle: "Dark liquid glass",
                description: "Cold graphite glass, sapphire chrome, aqua highlights, and crisp Apple-like contrast on a dark stage.",
                primary: Color(red: 120/255, green: 240/255, blue: 219/255),
                secondary: Color(red: 114/255, green: 157/255, blue: 255/255),
                action: Color(red: 255/255, green: 142/255, blue: 111/255),
                purple: Color(red: 142/255, green: 158/255, blue: 210/255),
                backgroundStart: Color(red: 6/255, green: 10/255, blue: 16/255),
                backgroundMid: Color(red: 12/255, green: 18/255, blue: 28/255),
                backgroundEnd: Color(red: 2/255, green: 4/255, blue: 9/255),
                surface: Color(red: 24/255, green: 34/255, blue: 52/255).opacity(0.90),
                elevated: Color(red: 11/255, green: 17/255, blue: 27/255).opacity(0.95),
                text: Color(red: 243/255, green: 247/255, blue: 255/255),
                muted: Color(red: 149/255, green: 164/255, blue: 194/255),
                border: Color.white.opacity(0.15),
                accentText: Color(red: 15/255, green: 18/255, blue: 28/255),
                scrim: Color.black.opacity(0.48),
                preferredScheme: .dark
            )
        }
    }
}

struct AppPalette {
    let name: String
    let subtitle: String
    let description: String
    let primary: Color
    let secondary: Color
    let action: Color
    let purple: Color
    let backgroundStart: Color
    let backgroundMid: Color
    let backgroundEnd: Color
    let surface: Color
    let elevated: Color
    let text: Color
    let muted: Color
    let border: Color
    let accentText: Color
    let scrim: Color
    let preferredScheme: ColorScheme
    // Status colours many screens used as fixed system colours. Older themes keep the system ones.
    var highlight: Color = .yellow
    var danger: Color = .red
    var warm: Color = .orange
    var info: Color = .blue
    // Data colours for carbs and fat (design-1.6/data_colours.py): one fixed colour each, apart from the theme's
    // calories (primary), protein (secondary) and steps (action). Themes not in the picker keep the old pair.
    var carbs: Color = .orange
    var fat: Color = .yellow
}

func themeCardGradient(_ theme: AppTheme = .current) -> LinearGradient {
    switch theme {
    case .original:
        return LinearGradient(
            colors: [Color.appSurface, Color.appElevated],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case .originalV2:
        return LinearGradient(
            colors: [
                theme.palette.surface,
                theme.palette.secondary.opacity(0.12),
                theme.palette.elevated
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case .cleanLight:
        return LinearGradient(
            colors: [
                theme.palette.surface,
                theme.palette.secondary.opacity(0.10),
                theme.palette.primary.opacity(0.07),
                theme.palette.elevated
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case .performanceDark:
        return LinearGradient(
            colors: [
                theme.palette.surface,
                theme.palette.secondary.opacity(0.09),
                theme.palette.primary.opacity(0.06),
                theme.palette.elevated
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case .earthFuel:
        return LinearGradient(
            colors: [
                theme.palette.elevated,
                theme.palette.surface,
                theme.palette.secondary.opacity(0.06),
                theme.palette.elevated
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
        // a steel plate: lit from above, darker below, no coloured tint
        return LinearGradient(colors: [theme.palette.surface, theme.palette.elevated], startPoint: .top, endPoint: .bottom)
    case .iphoneGlass:
        return LinearGradient(
            colors: [
                Color.white.opacity(0.16),
                theme.palette.surface,
                theme.palette.secondary.opacity(0.13),
                theme.palette.elevated
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

func themeChromeGradient(_ theme: AppTheme = .current) -> LinearGradient {
    switch theme {
    case .original:
        return LinearGradient(colors: [Color.appSurface, Color.appElevated], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .originalV2:
        return LinearGradient(colors: [theme.palette.primary.opacity(0.22), theme.palette.surface, theme.palette.elevated], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .cleanLight:
        return LinearGradient(colors: [theme.palette.primary.opacity(0.14), theme.palette.secondary.opacity(0.08), theme.palette.elevated], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .performanceDark:
        return LinearGradient(colors: [theme.palette.primary.opacity(0.10), theme.palette.surface, theme.palette.elevated], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .earthFuel:
        return LinearGradient(colors: [theme.palette.elevated, theme.palette.secondary.opacity(0.08), theme.palette.surface], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
        return LinearGradient(colors: [theme.palette.surface, theme.palette.elevated], startPoint: .top, endPoint: .bottom)
    case .iphoneGlass:
        return LinearGradient(colors: [Color.white.opacity(0.14), theme.palette.secondary.opacity(0.18), theme.palette.elevated], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

func themeShadowColor(_ theme: AppTheme = .current) -> Color {
    switch theme {
    case .original:
        return Color.black.opacity(0.22)
    case .originalV2:
        return theme.palette.primary.opacity(0.18)
    case .cleanLight:
        return theme.palette.secondary.opacity(0.16)
    case .performanceDark:
        return theme.palette.primary.opacity(0.14)
    case .earthFuel:
        return theme.palette.secondary.opacity(0.28)
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
        // steel does not glow: only hot metal does, and that comes from the rings and buttons themselves
        return Color.black.opacity(0.55)
    case .iphoneGlass:
        return theme.palette.secondary.opacity(0.22)
    }
}

func themePrimaryButtonGradient(_ theme: AppTheme = .current) -> LinearGradient {
    switch theme {
    case .original:
        return LinearGradient(colors: [theme.palette.primary, theme.palette.primary.opacity(0.92)], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .originalV2:
        return LinearGradient(colors: [theme.palette.primary, theme.palette.action], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .cleanLight:
        return LinearGradient(colors: [theme.palette.primary, theme.palette.secondary.opacity(0.92)], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .performanceDark:
        return LinearGradient(colors: [theme.palette.primary, theme.palette.action], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .earthFuel:
        return LinearGradient(colors: [theme.palette.primary, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
        // metal at forging heat: orange to bright straw
        return LinearGradient(colors: [theme.palette.primary, ForgeHeat.ramps(theme).heat[3]], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .iphoneGlass:
        return LinearGradient(colors: [theme.palette.secondary, theme.palette.primary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

func themeAccentButtonGradient(_ theme: AppTheme = .current) -> LinearGradient {
    switch theme {
    case .original:
        return LinearGradient(colors: [theme.palette.action, Color(red: 1.0, green: 0.62, blue: 0.18)], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .originalV2:
        return LinearGradient(colors: [theme.palette.secondary, theme.palette.action], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .cleanLight:
        return LinearGradient(colors: [theme.palette.action, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .performanceDark:
        return LinearGradient(colors: [theme.palette.secondary, theme.palette.primary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .earthFuel:
        return LinearGradient(colors: [theme.palette.action, theme.palette.primary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
        return LinearGradient(colors: [theme.palette.action, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .iphoneGlass:
        return LinearGradient(colors: [theme.palette.purple, theme.palette.action], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

func themeIdentityButtonGradient(_ theme: AppTheme = .current) -> LinearGradient {
    switch theme {
    case .original:
        return LinearGradient(colors: [theme.palette.purple, theme.palette.purple.opacity(0.86)], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .originalV2:
        return LinearGradient(colors: [theme.palette.action, theme.palette.primary.opacity(0.92)], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .cleanLight:
        return LinearGradient(colors: [theme.palette.secondary, theme.palette.primary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .performanceDark:
        return LinearGradient(colors: [theme.palette.action, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .earthFuel:
        return LinearGradient(colors: [theme.palette.purple, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
        // violet to blue, the order temper colours appear on steel
        return LinearGradient(colors: [theme.palette.purple, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .iphoneGlass:
        return LinearGradient(colors: [theme.palette.primary, theme.palette.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension Color {
    static var neonGreen: Color { AppTheme.current.palette.primary }
    static var neonCyan: Color { AppTheme.current.palette.secondary }
    static var darkGrey: Color { AppTheme.current.palette.backgroundMid }
    static var fitOrange: Color { AppTheme.current.palette.action }
    static var fitPurple: Color { AppTheme.current.palette.purple }
    static var appText: Color { AppTheme.current.palette.text }
    static var appMuted: Color { AppTheme.current.palette.muted }
    static var appAccentText: Color { AppTheme.current.palette.accentText }
    static var appSurface: Color { AppTheme.current.palette.surface }
    static var appElevated: Color { AppTheme.current.palette.elevated }
    static var appBorder: Color { AppTheme.current.palette.border }
    static var appBackgroundStart: Color { AppTheme.current.palette.backgroundStart }
    static var appBackgroundMid: Color { AppTheme.current.palette.backgroundMid }
    static var appBackgroundEnd: Color { AppTheme.current.palette.backgroundEnd }
    static var appScrim: Color { AppTheme.current.palette.scrim }
}

// Status colours from the theme. Declared on ShapeStyle so both `Color.fitYellow` and `.fill(.fitYellow)` work,
// exactly where the screens used `.yellow`, `.red`, `.orange` and `.blue` before.
extension ShapeStyle where Self == Color {
    static var fitYellow: Color { AppTheme.current.palette.highlight }
    static var fitRed: Color { AppTheme.current.palette.danger }
    static var fitWarm: Color { AppTheme.current.palette.warm }
    static var fitBlue: Color { AppTheme.current.palette.info }

    // MARK: colour means data (1.6)
    // Every metric has one colour, the same on every screen and in every theme: its ring, bar, chart line, macro
    // dot and icon. Numbers themselves are white (appText). A chosen tab or chip is lit with the theme gradient
    // (selectionFill below), unchosen ones are neutral.
    // Red (dataOver) is the only state colour: over a limit, an error, a delete.
    static var dataKcal: Color { AppTheme.current.palette.primary }
    static var dataProtein: Color { AppTheme.current.palette.secondary }
    static var dataSteps: Color { AppTheme.current.palette.action }
    static var dataCarbs: Color { AppTheme.current.palette.carbs }
    static var dataFat: Color { AppTheme.current.palette.fat }
    static var dataOver: Color { AppTheme.current.palette.danger }
}

// MARK: selection (1.6.25)
// A chosen tab, chip, segment, range or option must read at a glance: it is filled with the theme's main gradient
// (the same as the main button) and carries the dark accent text; the ones not chosen stay neutral and muted.
// Never mark a choice with a faint white wash or an underline alone.
extension Color {
    /// the colour of a chosen control (glow, single-colour fills)
    static var appSelected: Color { AppTheme.current.palette.primary }
    /// text and icons on a chosen control
    static var appOnSelected: Color { AppTheme.current.palette.accentText }
}

extension View {
    /// Background, edge and glow of a selectable control. Set the label colour yourself:
    /// `isSelected ? .appOnSelected : .appMuted` (or `.appText` where the unchosen label is primary content).
    func selectionFill<S: InsettableShape>(_ isSelected: Bool, in shape: S, idle: Color = .appSurface) -> some View {
        self
            .background(shape.fill(isSelected ? AnyShapeStyle(themePrimaryButtonGradient()) : AnyShapeStyle(idle)))
            .overlay(shape.strokeBorder(isSelected ? Color.white.opacity(0.18) : Color.appBorder, lineWidth: 1))
            .shadow(color: isSelected ? Color.appSelected.opacity(0.38) : .clear, radius: 8, x: 0, y: 2)
    }

    func selectionFill(_ isSelected: Bool, cornerRadius: CGFloat = 12, idle: Color = .appSurface) -> some View {
        selectionFill(isSelected, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), idle: idle)
    }
}

/// Forge: colours of hot metal, used where the theme draws heat. Each Forge variant has its own fire.
struct ForgeRamps {
    /// the main ring and buttons: dark at the start, hottest (nearly white) at the tip
    let heat: [Color]
    /// the protein ring
    let temper: [Color]
    /// the steps ring
    let patina: [Color]
    /// the opaque steel the diary list sits on (the "elevated" colour without transparency), so rows blend into it
    let plate: Color
    /// a second fire against the main one (the variants: amber on cobalt, magenta on emerald...): it carries protein
    /// and lights the screen from below and from the other side of the header. The original Forge has none.
    var spark: Color? = nil
}

enum ForgeHeat {
    static var heat: [Color] { ramps().heat }
    static var temper: [Color] { ramps().temper }
    static var patina: [Color] { ramps().patina }
    static var plate: Color { ramps().plate }

    static func ramps(_ theme: AppTheme = .current) -> ForgeRamps {
        switch theme {
        case .forgeCobalt: return forgeCobalt
        case .forgeEmerald: return forgeEmerald
        case .forgeArc: return forgeArc
        case .forgeRose: return forgeRose
        case .neon: return neon
        default: return ember
        }
    }

    /// dull red -> cherry -> orange -> straw -> white heat; temper violet -> blue; copper patina
    static let ember = ForgeRamps(
        heat: [Color(.displayP3, red: 0.4779, green: 0.1275, blue: 0.1232), Color(.displayP3, red: 0.7496, green: 0.2443, blue: 0.1476), Color(.displayP3, red: 0.9895, green: 0.6041, blue: 0.1872), Color(.displayP3, red: 0.9962, green: 0.8545, blue: 0.4658), Color(.displayP3, red: 0.9947, green: 0.9800, blue: 0.8699)],
        temper: [Color(.displayP3, red: 0.3246, green: 0.1575, blue: 0.6296), Color(.displayP3, red: 0.3338, green: 0.4175, blue: 0.8971), Color(.displayP3, red: 0.5537, green: 0.7461, blue: 0.9921), Color(.displayP3, red: 0.7817, green: 0.9049, blue: 0.9965)],
        patina: [Color(.displayP3, red: 0.1431, green: 0.3927, blue: 0.4069), Color(.displayP3, red: 0.2571, green: 0.6581, blue: 0.6069), Color(.displayP3, red: 0.3676, green: 0.9210, blue: 0.7520), Color(.displayP3, red: 0.7786, green: 0.9852, blue: 0.8770)],
        plate: Color(red: 18/255, green: 21/255, blue: 25/255)
    )
    static let forgeCobalt = ForgeRamps(
        heat: [Color(.displayP3, red: 0.1296, green: 0.0506, blue: 0.4809), Color(.displayP3, red: 0.1548, green: 0.1648, blue: 0.9489), Color(.displayP3, red: 0.3487, green: 0.5682, blue: 0.9878), Color(.displayP3, red: 0.4061, green: 0.8760, blue: 0.9939), Color(.displayP3, red: 0.8801, green: 0.9889, blue: 0.9969)],
        temper: [Color(.displayP3, red: 0.5337, green: 0.0772, blue: 0.1618), Color(.displayP3, red: 0.8045, green: 0.3032, blue: 0.1086), Color(.displayP3, red: 0.9936, green: 0.6829, blue: 0.4092), Color(.displayP3, red: 0.9970, green: 0.8727, blue: 0.7065)],
        patina: [Color(.displayP3, red: 0.0259, green: 0.3455, blue: 0.4043), Color(.displayP3, red: 0.0696, green: 0.5832, blue: 0.5931), Color(.displayP3, red: 0.2235, green: 0.8991, blue: 0.7898), Color(.displayP3, red: 0.6408, green: 0.9924, blue: 0.8545)],
        plate: Color(red: 17/255, green: 21/255, blue: 25/255),
        spark: Color(.displayP3, red: 0.9936, green: 0.6829, blue: 0.4092)
    )
    static let forgeEmerald = ForgeRamps(
        heat: [Color(.displayP3, red: 0.0321, green: 0.2161, blue: 0.4226), Color(.displayP3, red: 0.0588, green: 0.5229, blue: 0.5819), Color(.displayP3, red: 0.2069, green: 0.8633, blue: 0.5462), Color(.displayP3, red: 0.8221, green: 0.9653, blue: 0.2269), Color(.displayP3, red: 0.9967, green: 0.9800, blue: 0.6929)],
        temper: [Color(.displayP3, red: 0.3770, green: 0.0867, blue: 0.6245), Color(.displayP3, red: 0.7310, green: 0.1514, blue: 0.8202), Color(.displayP3, red: 0.9740, green: 0.2314, blue: 0.7598), Color(.displayP3, red: 0.9816, green: 0.5946, blue: 0.7359)],
        patina: [Color(.displayP3, red: 0.0599, green: 0.3098, blue: 0.5327), Color(.displayP3, red: 0.0928, green: 0.5464, blue: 0.7622), Color(.displayP3, red: 0.3682, green: 0.8476, blue: 0.9876), Color(.displayP3, red: 0.7040, green: 0.9527, blue: 0.9917)],
        plate: Color(red: 20/255, green: 20/255, blue: 25/255),
        spark: Color(.displayP3, red: 0.9740, green: 0.2314, blue: 0.7598)
    )
    static let forgeArc = ForgeRamps(
        heat: [Color(.displayP3, red: 0.0935, green: 0.0539, blue: 0.4989), Color(.displayP3, red: 0.3566, green: 0.1260, blue: 0.8530), Color(.displayP3, red: 0.6439, green: 0.4008, blue: 0.9875), Color(.displayP3, red: 0.9770, green: 0.4184, blue: 0.7354), Color(.displayP3, red: 0.9977, green: 0.8861, blue: 0.9076)],
        temper: [Color(.displayP3, red: 0.0579, green: 0.2981, blue: 0.5670), Color(.displayP3, red: 0.0928, green: 0.5464, blue: 0.7622), Color(.displayP3, red: 0.3858, green: 0.8805, blue: 0.9891), Color(.displayP3, red: 0.7212, green: 0.9858, blue: 0.9938)],
        patina: [Color(.displayP3, red: 0.0264, green: 0.3562, blue: 0.3447), Color(.displayP3, red: 0.0701, green: 0.5987, blue: 0.4882), Color(.displayP3, red: 0.4187, green: 0.9892, blue: 0.6786), Color(.displayP3, red: 0.8167, green: 0.9982, blue: 0.8268)],
        plate: Color(red: 18/255, green: 21/255, blue: 25/255),
        spark: Color(.displayP3, red: 0.3858, green: 0.8805, blue: 0.9891)
    )
    static let forgeRose = ForgeRamps(
        heat: [Color(.displayP3, red: 0.3421, green: 0.0454, blue: 0.3511), Color(.displayP3, red: 0.6636, green: 0.1131, blue: 0.5109), Color(.displayP3, red: 0.9732, green: 0.2593, blue: 0.6209), Color(.displayP3, red: 0.9930, green: 0.6319, blue: 0.4447), Color(.displayP3, red: 0.9977, green: 0.9101, blue: 0.7473)],
        temper: [Color(.displayP3, red: 0.0364, green: 0.3179, blue: 0.5129), Color(.displayP3, red: 0.0681, green: 0.5601, blue: 0.7111), Color(.displayP3, red: 0.2305, green: 0.9058, blue: 0.9584), Color(.displayP3, red: 0.7120, green: 0.9942, blue: 0.9599)],
        patina: [Color(.displayP3, red: 0.3551, green: 0.0899, blue: 0.6519), Color(.displayP3, red: 0.4595, green: 0.3753, blue: 0.9608), Color(.displayP3, red: 0.4343, green: 0.5272, blue: 0.9687), Color(.displayP3, red: 0.5503, green: 0.6912, blue: 0.9761)],
        plate: Color(red: 16/255, green: 22/255, blue: 24/255),
        spark: Color(.displayP3, red: 0.2305, green: 0.9058, blue: 0.9584)
    )

    /// Neon: one hue per metric, dark at the start and pale at the tip - no hue shift, so the colour stays the data
    static let neon = ForgeRamps(
        heat: [Color(.displayP3, red: 0.2647, green: 0.3389, blue: 0.0197), Color(.displayP3, red: 0.4443, green: 0.5602, blue: 0.0554), Color(.displayP3, red: 0.7785, green: 0.9626, blue: 0.2233), Color(.displayP3, red: 0.8650, green: 0.9900, blue: 0.4700), Color(.displayP3, red: 0.9287, green: 0.9989, blue: 0.7911)],
        temper: [Color(.displayP3, red: 0.5129, green: 0.0312, blue: 0.3490), Color(.displayP3, red: 0.8175, green: 0.1460, blue: 0.5724), Color(.displayP3, red: 0.9914, green: 0.3976, blue: 0.7388), Color(.displayP3, red: 0.9824, green: 0.6052, blue: 0.8024)],
        patina: [Color(.displayP3, red: 0.0234, green: 0.3087, blue: 0.5450), Color(.displayP3, red: 0.0637, green: 0.5130, blue: 0.8821), Color(.displayP3, red: 0.4533, green: 0.7172, blue: 0.9910), Color(.displayP3, red: 0.6217, green: 0.8026, blue: 0.9936)],
        plate: Color(red: 19/255, green: 21/255, blue: 25/255)
    )

    /// a few fixed sparks in the glow behind the header (points from the screen centre)
    static let sparks: [(x: CGFloat, y: CGFloat, size: CGFloat, opacity: Double)] = [
        (-150, -372, 2.5, 0.75), (-96, -398, 2, 0.55), (-40, -360, 3, 0.80), (58, -404, 2, 0.60),
        (118, -378, 2.5, 0.70), (164, -350, 2, 0.45), (-178, -336, 2, 0.40), (10, -412, 2, 0.50)
    ]
}

/// The stroke for a progress ring. Forge draws its rings as metal heating up: dark at the start of the arc,
/// hottest at the tip, so a fuller ring is a hotter one. Every other theme keeps the plain colour.
func themeRingStyle(for color: Color, theme: AppTheme = .current) -> AnyShapeStyle {
    guard theme.isForge else { return AnyShapeStyle(color) }
    let palette = theme.palette
    let ramp: [Color]
    switch color {
    case palette.primary: ramp = ForgeHeat.ramps(theme).heat
    case palette.secondary: ramp = ForgeHeat.ramps(theme).temper
    case palette.action: ramp = ForgeHeat.ramps(theme).patina
    default: return AnyShapeStyle(color)
    }
    return AnyShapeStyle(AngularGradient(colors: ramp, center: .center, startAngle: .degrees(-14), endAngle: .degrees(346)))
}

func isPastelDayTheme(_ theme: AppTheme = .current) -> Bool {
    theme == .earthFuel || theme == .iphoneGlass
}

func isIPhoneGlassTheme(_ theme: AppTheme = .current) -> Bool {
    theme == .iphoneGlass
}

func isLightAppTheme(_ theme: AppTheme = .current) -> Bool {
    theme.palette.preferredScheme == .light
}

struct ThemeSelectionView: View {
    var isFirstRun: Bool
    var onContinue: () -> Void

    @AppStorage(AppTheme.storageKey) private var savedThemeID = AppTheme.defaultID
    @State private var previewThemeID = ""

    private var selectedTheme: AppTheme {
        AppTheme.resolvedTheme(for: previewThemeID.isEmpty ? savedThemeID : previewThemeID)
    }

    var body: some View {
        ZStack {
            themeBackground(selectedTheme)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    ThemePickerGrid(selectedThemeID: $previewThemeID)
                    selectedThemeStory
                    continueButton
                }
                .padding(.horizontal, 22)
                .padding(.top, 34)
                .padding(.bottom, 28)
            }
        }
        .preferredColorScheme(selectedTheme.palette.preferredScheme)
        .onAppear {
            previewThemeID = AppTheme.normalizedSelectableID(for: savedThemeID)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 10) {
                    Text(isFirstRun ? "CHOOSE YOUR VIBE" : "APP THEME")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.neonGreen)
                        .tracking(1.1)

                    Text(isFirstRun ? "Make ShapeForge feel like yours." : "Change the mood anytime.")
                        .font(.system(size: 34, weight: .black))
                        .foregroundColor(.appText)
                        .lineSpacing(0)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                if !isFirstRun {
                    Button { savedThemeID = previewThemeID; onContinue() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundColor(.appMuted)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("Original stays untouched. Neon Core is the premium neon remix, Pastel Day is the soft daylight alternative, and Forge is blackened steel with metal glowing hot, in five fires.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.appMuted)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var selectedThemeStory: some View {
        let palette = selectedTheme.palette

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(palette.name)
                        .font(.system(size: 22, weight: .black))
                        .foregroundColor(.appText)

                    Text(palette.subtitle)
                        .font(.caption)
                        .fontWeight(.heavy)
                        .foregroundColor(.neonGreen)
                }

                Spacer()

                HStack(spacing: -5) {
                    swatch(palette.primary)
                    swatch(palette.secondary)
                    swatch(palette.action)
                }
            }

            Text(palette.description)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appMuted)
                .lineSpacing(3)

            HStack(spacing: 9) {
                previewMetric(title: "Calories", value: "640", color: .neonGreen)
                previewMetric(title: "Protein", value: "142g", color: .neonCyan)
                previewMetric(title: "Streak", value: "3", color: .fitOrange)
            }
        }
        .padding(17)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(themeCardGradient(selectedTheme))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.appBorder, lineWidth: 1))
        )
        .shadow(color: themeShadowColor(selectedTheme), radius: 18, x: 0, y: 10)
    }

    private var continueButton: some View {
        Button {
            savedThemeID = previewThemeID
            onContinue()
        } label: {
            HStack {
                Text(isFirstRun ? "Start with \(selectedTheme.palette.name)" : "Use \(selectedTheme.palette.name)")
                    .font(.system(size: 16, weight: .black))

                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .black))
            }
            .foregroundColor(.appAccentText)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                Capsule()
                    .fill(themePrimaryButtonGradient(selectedTheme))
                    .shadow(color: themeShadowColor(selectedTheme).opacity(0.85), radius: 18, x: 0, y: 8)
            )
        }
        .buttonStyle(.plain)
    }

    private func previewMetric(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 8, weight: .heavy))
                .foregroundColor(.appMuted)
                .tracking(0.6)

            Text(value)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 17).fill(themeChromeGradient(selectedTheme)))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.appBorder, lineWidth: 1))
    }

    private func swatch(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 28, height: 28)
            .overlay(Circle().stroke(Color.appText.opacity(0.22), lineWidth: 1))
    }
}

struct ThemePickerGrid: View {
    @Binding var selectedThemeID: String

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(AppTheme.selectableThemes) { theme in
                ThemeChoiceCard(
                    theme: theme,
                    isSelected: selectedThemeID == theme.rawValue
                ) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        selectedThemeID = theme.rawValue
                    }
                }
            }
        }
        .onAppear(perform: normalizeSelection)
    }

    private func normalizeSelection() {
        let normalized = AppTheme.normalizedSelectableID(for: selectedThemeID)
        guard normalized != selectedThemeID else { return }
        selectedThemeID = normalized
    }
}

private struct ThemeChoiceCard: View {
    var theme: AppTheme
    var isSelected: Bool
    var onTap: () -> Void

    private var palette: AppPalette { theme.palette }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(
                            LinearGradient(
                                colors: [palette.backgroundStart, palette.backgroundMid, palette.backgroundEnd],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 102)
                        .overlay {
                            ThemePreviewAtmosphere(theme: theme)
                                .clipShape(RoundedRectangle(cornerRadius: 22))
                        }

                    HStack(spacing: 6) {
                        Capsule().fill(palette.primary).frame(width: 36, height: 8)
                        Capsule().fill(palette.secondary).frame(width: 24, height: 8)
                        Capsule().fill(palette.action).frame(width: 14, height: 8)
                    }
                    .padding(13)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(palette.primary)
                            .padding(12)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(palette.name)
                        .font(.system(size: 15, weight: .black))
                        .foregroundColor(.appText)

                    Text(palette.subtitle)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.appMuted)
                        .lineLimit(1)
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 26)
                    .fill(themeCardGradient(theme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26)
                            .stroke(isSelected ? theme.palette.primary : Color.appBorder, lineWidth: isSelected ? 2.5 : 1)
                    )
            )
            .shadow(color: isSelected ? themeShadowColor(theme) : Color.clear, radius: 14, x: 0, y: 8)
        }
        .buttonStyle(.plain)
    }
}

private struct ThemePreviewAtmosphere: View {
    var theme: AppTheme

    private var palette: AppPalette { theme.palette }

    var body: some View {
        ZStack {
            switch theme {
            case .original:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.secondary.opacity(0.22), .clear],
                            center: .center,
                            startRadius: 2,
                            endRadius: 42
                        )
                    )
                    .frame(width: 92, height: 92)
                    .offset(x: 38, y: -26)

                RoundedRectangle(cornerRadius: 20)
                    .fill(palette.primary.opacity(0.16))
                    .frame(width: 88, height: 34)
                    .rotationEffect(.degrees(-18))
                    .offset(x: -18, y: 24)
            case .originalV2:
                RoundedRectangle(cornerRadius: 24)
                    .fill(
                        LinearGradient(
                            colors: [palette.secondary.opacity(0.24), .clear, palette.primary.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .padding(6)

                RoundedRectangle(cornerRadius: 22)
                    .fill(palette.primary.opacity(0.18))
                    .frame(width: 96, height: 30)
                    .rotationEffect(.degrees(22))
                    .offset(x: -12, y: 18)
            case .cleanLight:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.primary.opacity(0.22), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 44
                        )
                    )
                    .frame(width: 88, height: 88)
                    .offset(x: -30, y: 18)

                RoundedRectangle(cornerRadius: 18)
                    .fill(palette.secondary.opacity(0.24))
                    .frame(width: 96, height: 22)
                    .rotationEffect(.degrees(-12))
                    .offset(x: 28, y: -12)

                RoundedRectangle(cornerRadius: 22)
                    .fill(palette.action.opacity(0.16))
                    .frame(width: 76, height: 18)
                    .rotationEffect(.degrees(18))
                    .offset(x: 34, y: 24)
            case .performanceDark:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.primary.opacity(0.18), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 40
                        )
                    )
                    .frame(width: 82, height: 82)
                    .offset(x: -28, y: 18)

                RoundedRectangle(cornerRadius: 14)
                    .fill(palette.secondary.opacity(0.18))
                    .frame(width: 90, height: 18)
                    .offset(x: 26, y: -18)

                RoundedRectangle(cornerRadius: 18)
                    .fill(palette.action.opacity(0.14))
                    .frame(width: 72, height: 20)
                    .rotationEffect(.degrees(-14))
                    .offset(x: 18, y: 20)
            case .earthFuel:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.action.opacity(0.18), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 42
                        )
                    )
                    .frame(width: 82, height: 82)
                    .offset(x: -30, y: -14)

                RoundedRectangle(cornerRadius: 22)
                    .fill(palette.secondary.opacity(0.22))
                    .frame(width: 104, height: 26)
                    .rotationEffect(.degrees(-10))
                    .offset(x: 24, y: -8)

                RoundedRectangle(cornerRadius: 18)
                    .fill(palette.primary.opacity(0.18))
                    .frame(width: 78, height: 18)
                    .rotationEffect(.degrees(14))
                    .offset(x: -2, y: 24)
            case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose, .neon:
                Ellipse()
                    .fill(
                        EllipticalGradient(
                            colors: [palette.primary.opacity(0.55), ForgeHeat.ramps(theme).heat[1].opacity(0.22), .clear],
                            center: .center,
                            startRadiusFraction: 0,
                            endRadiusFraction: 0.5
                        )
                    )
                    .frame(width: 210, height: 90)
                    .offset(y: 52)

                Capsule()
                    .fill(LinearGradient(colors: ForgeHeat.ramps(theme).heat, startPoint: .leading, endPoint: .trailing))
                    .frame(width: 92, height: 9)
                    .shadow(color: palette.primary.opacity(0.8), radius: 6)
                    .offset(x: 26, y: -18)
            case .iphoneGlass:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [palette.secondary.opacity(0.28), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 48
                        )
                    )
                    .frame(width: 90, height: 90)
                    .offset(x: 34, y: -18)

                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 108, height: 30)
                    .rotationEffect(.degrees(-10))
                    .offset(x: -20, y: 18)

                RoundedRectangle(cornerRadius: 18)
                    .fill(palette.primary.opacity(0.16))
                    .frame(width: 78, height: 18)
                    .rotationEffect(.degrees(14))
                    .offset(x: 28, y: 28)
            }
        }
    }
}

func themeBackground(_ theme: AppTheme = .current) -> some View {
    LinearGradient(
        colors: [
            theme.palette.backgroundStart,
            theme.palette.backgroundMid,
            theme.palette.backgroundEnd
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    .overlay {
        ZStack {
        switch theme {
        case .original:
            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.secondary.opacity(0.28), theme.palette.secondary.opacity(0.08), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 160
                    )
                )
                .frame(width: 320, height: 320)
                .offset(x: 148, y: -148)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.primary.opacity(0.24), theme.palette.primary.opacity(0.06), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 180
                    )
                )
                .frame(width: 360, height: 360)
                .offset(x: -148, y: 310)

            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.secondary.opacity(0.12), theme.palette.primary.opacity(0.06), .clear],
                        center: .center,
                        startRadius: 4,
                        endRadius: 120
                    )
                )
                .frame(width: 240, height: 160)
                .offset(x: -60, y: 80)
        case .originalV2:
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            theme.palette.secondary.opacity(0.16),
                            .clear,
                            theme.palette.primary.opacity(0.12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 520, height: 280)
                .rotationEffect(.degrees(-18))
                .offset(x: 50, y: -130)

            Ellipse()
                .fill(theme.palette.primary.opacity(0.12))
                .frame(width: 360, height: 220)
                .offset(x: -70, y: -220)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.secondary.opacity(0.16), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 140
                    )
                )
                .frame(width: 280, height: 280)
                .offset(x: 150, y: -160)

            RoundedRectangle(cornerRadius: 46)
                .fill(theme.palette.action.opacity(0.10))
                .frame(width: 260, height: 84)
                .rotationEffect(.degrees(14))
                .offset(x: -170, y: 330)
        case .cleanLight:
            Ellipse()
                .fill(theme.palette.primary.opacity(0.16))
                .frame(width: 320, height: 220)
                .offset(x: -140, y: -250)

            RoundedRectangle(cornerRadius: 70)
                .fill(theme.palette.secondary.opacity(0.14))
                .frame(width: 280, height: 94)
                .rotationEffect(.degrees(-15))
                .offset(x: 170, y: -130)

            RoundedRectangle(cornerRadius: 44)
                .fill(theme.palette.action.opacity(0.12))
                .frame(width: 200, height: 62)
                .rotationEffect(.degrees(15))
                .offset(x: -32, y: 330)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.secondary.opacity(0.12), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 130
                    )
                )
                .frame(width: 260, height: 260)
                .offset(x: 132, y: 300)
        case .performanceDark:
            RoundedRectangle(cornerRadius: 220)
                .fill(theme.palette.secondary.opacity(0.10))
                .frame(width: 430, height: 130)
                .offset(x: 120, y: -285)

            RoundedRectangle(cornerRadius: 30)
                .fill(theme.palette.action.opacity(0.13))
                .frame(width: 220, height: 52)
                .offset(x: 174, y: -170)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.primary.opacity(0.14), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 110
                    )
                )
                .frame(width: 220, height: 220)
                .offset(x: -168, y: 312)

            RoundedRectangle(cornerRadius: 120)
                .fill(theme.palette.primary.opacity(0.08))
                .frame(width: 290, height: 84)
                .rotationEffect(.degrees(-18))
                .offset(x: -156, y: 340)
        case .earthFuel:
            Ellipse()
                .fill(theme.palette.action.opacity(0.20))
                .frame(width: 280, height: 180)
                .offset(x: -176, y: -264)

            RoundedRectangle(cornerRadius: 44)
                .fill(theme.palette.secondary.opacity(0.15))
                .frame(width: 290, height: 94)
                .rotationEffect(.degrees(-14))
                .offset(x: 164, y: -128)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.primary.opacity(0.16), .clear],
                        center: .center,
                        startRadius: 6,
                        endRadius: 108
                    )
                )
                .frame(width: 220, height: 220)
                .offset(x: 172, y: 292)

            RoundedRectangle(cornerRadius: 54)
                .fill(theme.palette.purple.opacity(0.12))
                .frame(width: 250, height: 78)
                .rotationEffect(.degrees(16))
                .offset(x: -44, y: 348)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.44), .clear],
                        center: .center,
                        startRadius: 2,
                        endRadius: 82
                    )
                )
                .frame(width: 150, height: 150)
                .offset(x: 30, y: -24)
        case .neon:
            // flat graphite: no glow, no sparks - the only light on the screen is the data
            EmptyView()
        case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
            // Forge glow behind the header, where the background is actually seen; sparks rise through it.
            // A second, weaker glow sits low above the dock. The middle stays cold steel.
            Rectangle()
                .fill(
                    EllipticalGradient(
                        colors: [ForgeHeat.ramps(theme).heat[1].opacity(0.34), ForgeHeat.ramps(theme).heat[0].opacity(0.14), .clear],
                        center: .center,
                        startRadiusFraction: 0,
                        endRadiusFraction: 0.5
                    )
                )
                .frame(width: 780, height: 320)
                .offset(x: 70, y: -470)

            if let spark = ForgeHeat.ramps(theme).spark {
                // the second fire: from the other side of the header, and from below
                Rectangle()
                    .fill(
                        EllipticalGradient(
                            colors: [spark.opacity(0.26), spark.opacity(0.08), .clear],
                            center: .center,
                            startRadiusFraction: 0,
                            endRadiusFraction: 0.5
                        )
                    )
                    .frame(width: 520, height: 260)
                    .offset(x: -190, y: -430)

                Rectangle()
                    .fill(
                        EllipticalGradient(
                            colors: [spark.opacity(0.22), ForgeHeat.ramps(theme).heat[1].opacity(0.08), .clear],
                            center: .center,
                            startRadiusFraction: 0,
                            endRadiusFraction: 0.5
                        )
                    )
                    .frame(width: 720, height: 320)
                    .offset(y: 420)
            } else {
                Rectangle()
                    .fill(
                        EllipticalGradient(
                            colors: [theme.palette.primary.opacity(0.16), ForgeHeat.ramps(theme).heat[1].opacity(0.06), .clear],
                            center: .center,
                            startRadiusFraction: 0,
                            endRadiusFraction: 0.5
                        )
                    )
                    .frame(width: 700, height: 300)
                    .offset(y: 420)
            }

            ForEach(ForgeHeat.sparks.indices, id: \.self) { index in
                let spark = ForgeHeat.sparks[index]
                let ramps = ForgeHeat.ramps(theme)
                Circle()
                    .fill(index.isMultiple(of: 3) ? ramps.heat[4] : (index.isMultiple(of: 2) ? (ramps.spark ?? ramps.heat[3]) : ramps.heat[3]))
                    .frame(width: spark.size, height: spark.size)
                    .shadow(color: theme.palette.primary.opacity(0.9), radius: spark.size * 1.6)
                    .opacity(spark.opacity)
                    .offset(x: spark.x, y: spark.y)
            }
        case .iphoneGlass:
            RoundedRectangle(cornerRadius: 90)
                .fill(theme.palette.secondary.opacity(0.18))
                .frame(width: 340, height: 110)
                .rotationEffect(.degrees(-13))
                .offset(x: 156, y: -246)

            Ellipse()
                .fill(theme.palette.purple.opacity(0.14))
                .frame(width: 260, height: 180)
                .offset(x: -182, y: -238)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [theme.palette.primary.opacity(0.16), .clear],
                        center: .center,
                        startRadius: 6,
                        endRadius: 112
                    )
                )
                .frame(width: 228, height: 228)
                .offset(x: 174, y: 298)

            RoundedRectangle(cornerRadius: 52)
                .fill(Color.white.opacity(0.08))
                .frame(width: 276, height: 82)
                .rotationEffect(.degrees(14))
                .offset(x: -60, y: 350)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.18), .clear],
                        center: .center,
                        startRadius: 2,
                        endRadius: 84
                    )
                )
                .frame(width: 150, height: 150)
                .offset(x: 16, y: -30)
        }
        }
        .allowsHitTesting(false)
    }
    .clipped()
    .ignoresSafeArea()
}
