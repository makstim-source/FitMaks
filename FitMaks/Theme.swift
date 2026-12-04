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

    static let storageKey = "selectedThemeID"
    static let defaultID = AppTheme.originalV2.rawValue
    static let areAlternateThemesEnabled = true
    static let selectableThemes: [AppTheme] = [.original, .originalV2, .earthFuel, .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose]

    var id: String { rawValue }

    /// Forge is a style with several fires: the same steel, layout and heating rings, each variant in its own colours.
    static let forgeThemes: [AppTheme] = [.forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose]
    var isForge: Bool { AppTheme.forgeThemes.contains(self) }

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
                preferredScheme: .dark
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
                preferredScheme: .dark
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
                preferredScheme: .light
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
                info: Color(.displayP3, red: 0.5537, green: 0.7461, blue: 0.9921)
            )
        case .forgeCobalt:
            // Forge in another fire; colours from design-1.4/forge/variants.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Cobalt",
                subtitle: "Steel & blue flame",
                description: "The same forge burning gas: a blue flame on dark steel, rings heating from deep cobalt to ice white.",
                primary: Color(.displayP3, red: 0.5663, green: 0.7617, blue: 0.9925),
                secondary: Color(.displayP3, red: 0.6115, green: 0.5025, blue: 0.9307),
                action: Color(.displayP3, red: 0.3551, green: 0.8994, blue: 0.6656),
                purple: Color(.displayP3, red: 0.9339, green: 0.3652, blue: 0.6402),
                backgroundStart: Color(red: 16/255, green: 20/255, blue: 25/255),
                backgroundMid: Color(red: 10/255, green: 14/255, blue: 18/255),
                backgroundEnd: Color(red: 4/255, green: 5/255, blue: 7/255),
                surface: Color(red: 31/255, green: 35/255, blue: 41/255).opacity(0.92),
                elevated: Color(red: 18/255, green: 21/255, blue: 25/255).opacity(0.96),
                text: Color(red: 241/255, green: 244/255, blue: 247/255),
                muted: Color(red: 167/255, green: 173/255, blue: 181/255),
                border: Color(red: 211/255, green: 216/255, blue: 222/255).opacity(0.13),
                accentText: Color(red: 11/255, green: 20/255, blue: 27/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9437, green: 0.9478, blue: 0.3767),
                danger: Color(.displayP3, red: 0.9296, green: 0.3607, blue: 0.4094),
                warm: Color(.displayP3, red: 0.5663, green: 0.7617, blue: 0.9925),
                info: Color(.displayP3, red: 0.6115, green: 0.5025, blue: 0.9307)
            )
        case .forgeEmerald:
            // Forge in another fire; colours from design-1.4/forge/variants.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Emerald",
                subtitle: "Steel & green flame",
                description: "Copper in the fire burns green: emerald heat on dark steel, rings glowing from deep green to pale lime.",
                primary: Color(.displayP3, red: 0.3424, green: 0.8784, blue: 0.5657),
                secondary: Color(.displayP3, red: 0.4916, green: 0.7163, blue: 0.9515),
                action: Color(.displayP3, red: 0.5713, green: 0.9529, blue: 0.9848),
                purple: Color(.displayP3, red: 0.6178, green: 0.4540, blue: 0.9165),
                backgroundStart: Color(red: 14/255, green: 22/255, blue: 21/255),
                backgroundMid: Color(red: 8/255, green: 15/255, blue: 15/255),
                backgroundEnd: Color(red: 3/255, green: 6/255, blue: 6/255),
                surface: Color(red: 28/255, green: 37/255, blue: 37/255).opacity(0.92),
                elevated: Color(red: 16/255, green: 22/255, blue: 22/255).opacity(0.96),
                text: Color(red: 239/255, green: 245/255, blue: 245/255),
                muted: Color(red: 163/255, green: 175/255, blue: 175/255),
                border: Color(red: 208/255, green: 218/255, blue: 217/255).opacity(0.13),
                accentText: Color(red: 11/255, green: 21/255, blue: 15/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9437, green: 0.9478, blue: 0.3767),
                danger: Color(.displayP3, red: 0.9293, green: 0.3737, blue: 0.3352),
                warm: Color(.displayP3, red: 0.3424, green: 0.8784, blue: 0.5657),
                info: Color(.displayP3, red: 0.4916, green: 0.7163, blue: 0.9515)
            )
        case .forgeArc:
            // Forge in another fire; colours from design-1.4/forge/variants.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Arc",
                subtitle: "Steel & arc light",
                description: "The violet light of an electric arc on dark steel, rings burning from deep indigo to white.",
                primary: Color(.displayP3, red: 0.6671, green: 0.4996, blue: 0.9775),
                secondary: Color(.displayP3, red: 0.4596, green: 0.7645, blue: 0.9447),
                action: Color(.displayP3, red: 0.3676, green: 0.9231, blue: 0.7350),
                purple: Color(.displayP3, red: 0.9416, green: 0.4751, blue: 0.6859),
                backgroundStart: Color(red: 20/255, green: 19/255, blue: 25/255),
                backgroundMid: Color(red: 13/255, green: 13/255, blue: 17/255),
                backgroundEnd: Color(red: 5/255, green: 5/255, blue: 7/255),
                surface: Color(red: 35/255, green: 34/255, blue: 40/255).opacity(0.92),
                elevated: Color(red: 21/255, green: 20/255, blue: 25/255).opacity(0.96),
                text: Color(red: 243/255, green: 243/255, blue: 247/255),
                muted: Color(red: 172/255, green: 171/255, blue: 181/255),
                border: Color(red: 215/255, green: 214/255, blue: 222/255).opacity(0.13),
                accentText: Color(red: 20/255, green: 17/255, blue: 26/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9738, green: 0.8690, blue: 0.4306),
                danger: Color(.displayP3, red: 0.9296, green: 0.3607, blue: 0.4094),
                warm: Color(.displayP3, red: 0.6671, green: 0.4996, blue: 0.9775),
                info: Color(.displayP3, red: 0.4596, green: 0.7645, blue: 0.9447)
            )
        case .forgeRose:
            // Forge in another fire; colours from design-1.4/forge/variants.py (Display P3, checked for contrast and colour-blind eyes)
            return AppPalette(
                name: "Forge Rose",
                subtitle: "Steel & rose heat",
                description: "Metal glowing rose on dark steel: rings heat from deep wine to pale pink.",
                primary: Color(.displayP3, red: 0.9340, green: 0.3549, blue: 0.6688),
                secondary: Color(.displayP3, red: 0.6628, green: 0.8082, blue: 0.9939),
                action: Color(.displayP3, red: 0.5754, green: 0.9765, blue: 0.8238),
                purple: Color(.displayP3, red: 0.5506, green: 0.5598, blue: 0.9889),
                backgroundStart: Color(red: 23/255, green: 18/255, blue: 22/255),
                backgroundMid: Color(red: 16/255, green: 12/255, blue: 15/255),
                backgroundEnd: Color(red: 6/255, green: 4/255, blue: 6/255),
                surface: Color(red: 38/255, green: 33/255, blue: 38/255).opacity(0.92),
                elevated: Color(red: 24/255, green: 19/255, blue: 23/255).opacity(0.96),
                text: Color(red: 246/255, green: 242/255, blue: 245/255),
                muted: Color(red: 178/255, green: 169/255, blue: 177/255),
                border: Color(red: 219/255, green: 213/255, blue: 219/255).opacity(0.13),
                accentText: Color(red: 26/255, green: 15/255, blue: 20/255),
                scrim: Color.black.opacity(0.60),
                preferredScheme: .dark,
                highlight: Color(.displayP3, red: 0.9738, green: 0.8690, blue: 0.4306),
                danger: Color(.displayP3, red: 0.8839, green: 0.3500, blue: 0.2160),
                warm: Color(.displayP3, red: 0.9340, green: 0.3549, blue: 0.6688),
                info: Color(.displayP3, red: 0.6628, green: 0.8082, blue: 0.9939)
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
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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
    case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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
        heat: [Color(.displayP3, red: 0.1037, green: 0.1427, blue: 0.6011), Color(.displayP3, red: 0.1615, green: 0.3814, blue: 0.8873), Color(.displayP3, red: 0.5663, green: 0.7617, blue: 0.9925), Color(.displayP3, red: 0.7261, green: 0.9052, blue: 0.9961), Color(.displayP3, red: 0.9342, green: 0.9869, blue: 0.9992)],
        temper: [Color(.displayP3, red: 0.4141, green: 0.1400, blue: 0.5120), Color(.displayP3, red: 0.6081, green: 0.2885, blue: 0.9023), Color(.displayP3, red: 0.6115, green: 0.5025, blue: 0.9307), Color(.displayP3, red: 0.7038, green: 0.6774, blue: 0.9450)],
        patina: [Color(.displayP3, red: 0.0264, green: 0.3567, blue: 0.3415), Color(.displayP3, red: 0.1684, green: 0.5895, blue: 0.5005), Color(.displayP3, red: 0.3551, green: 0.8994, blue: 0.6656), Color(.displayP3, red: 0.7058, green: 0.9808, blue: 0.8019)],
        plate: Color(red: 18/255, green: 21/255, blue: 25/255)
    )
    static let forgeEmerald = ForgeRamps(
        heat: [Color(.displayP3, red: 0.0945, green: 0.3070, blue: 0.2531), Color(.displayP3, red: 0.1589, green: 0.5435, blue: 0.3867), Color(.displayP3, red: 0.3424, green: 0.8784, blue: 0.5657), Color(.displayP3, red: 0.7350, green: 0.9804, blue: 0.5297), Color(.displayP3, red: 0.9632, green: 0.9951, blue: 0.8642)],
        temper: [Color(.displayP3, red: 0.1495, green: 0.1835, blue: 0.7367), Color(.displayP3, red: 0.2500, green: 0.4818, blue: 0.9018), Color(.displayP3, red: 0.4916, green: 0.7163, blue: 0.9515), Color(.displayP3, red: 0.6981, green: 0.8417, blue: 0.9643)],
        patina: [Color(.displayP3, red: 0.0939, green: 0.3333, blue: 0.4331), Color(.displayP3, red: 0.2085, green: 0.5604, blue: 0.6458), Color(.displayP3, red: 0.5713, green: 0.9529, blue: 0.9848), Color(.displayP3, red: 0.7801, green: 0.9877, blue: 0.9847)],
        plate: Color(red: 16/255, green: 22/255, blue: 22/255)
    )
    static let forgeArc = ForgeRamps(
        heat: [Color(.displayP3, red: 0.1974, green: 0.1153, blue: 0.5038), Color(.displayP3, red: 0.4223, green: 0.2261, blue: 0.8564), Color(.displayP3, red: 0.6671, green: 0.4996, blue: 0.9775), Color(.displayP3, red: 0.8808, green: 0.7526, blue: 0.9900), Color(.displayP3, red: 0.9794, green: 0.9463, blue: 0.9921)],
        temper: [Color(.displayP3, red: 0.1098, green: 0.2922, blue: 0.5642), Color(.displayP3, red: 0.2126, green: 0.5244, blue: 0.7934), Color(.displayP3, red: 0.4596, green: 0.7645, blue: 0.9447), Color(.displayP3, red: 0.6981, green: 0.8804, blue: 0.9692)],
        patina: [Color(.displayP3, red: 0.0263, green: 0.3542, blue: 0.3569), Color(.displayP3, red: 0.0700, green: 0.5933, blue: 0.5284), Color(.displayP3, red: 0.3676, green: 0.9231, blue: 0.7350), Color(.displayP3, red: 0.7802, green: 0.9852, blue: 0.8733)],
        plate: Color(red: 21/255, green: 20/255, blue: 25/255)
    )
    static let forgeRose = ForgeRamps(
        heat: [Color(.displayP3, red: 0.4074, green: 0.1029, blue: 0.1559), Color(.displayP3, red: 0.7020, green: 0.2043, blue: 0.3740), Color(.displayP3, red: 0.9340, green: 0.3549, blue: 0.6688), Color(.displayP3, red: 0.9707, green: 0.7686, blue: 0.8886), Color(.displayP3, red: 0.9923, green: 0.9428, blue: 0.9766)],
        temper: [Color(.displayP3, red: 0.1985, green: 0.1781, blue: 0.7171), Color(.displayP3, red: 0.2992, green: 0.4696, blue: 0.9018), Color(.displayP3, red: 0.6628, green: 0.8082, blue: 0.9939), Color(.displayP3, red: 0.8676, green: 0.9319, blue: 0.9977)],
        patina: [Color(.displayP3, red: 0.0263, green: 0.3542, blue: 0.3569), Color(.displayP3, red: 0.1391, green: 0.5888, blue: 0.5269), Color(.displayP3, red: 0.5754, green: 0.9765, blue: 0.8238), Color(.displayP3, red: 0.8202, green: 0.9875, blue: 0.8949)],
        plate: Color(red: 24/255, green: 19/255, blue: 23/255)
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
                            .stroke(isSelected ? theme.palette.primary.opacity(0.60) : Color.appBorder, lineWidth: isSelected ? 1.5 : 1)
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
            case .forge, .forgeCobalt, .forgeEmerald, .forgeArc, .forgeRose:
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

            ForEach(ForgeHeat.sparks.indices, id: \.self) { index in
                let spark = ForgeHeat.sparks[index]
                Circle()
                    .fill(index.isMultiple(of: 3) ? ForgeHeat.ramps(theme).heat[4] : ForgeHeat.ramps(theme).heat[3])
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
