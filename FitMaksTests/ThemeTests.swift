import SwiftUI
import Testing
@testable import FitMaks

struct ThemeTests {
    @Test func forgeReplacesIPhoneGlassInThePicker() {
        #expect(AppTheme.selectableThemes.contains(.forge))
        #expect(!AppTheme.selectableThemes.contains(.iphoneGlass))
        #expect(AppTheme.resolvedTheme(for: "iphone_glass") == .forge)
        #expect(AppTheme.normalizedSelectableID(for: "iphone_glass") == "forge")
        #expect(AppTheme.resolvedTheme(for: "forge") == .forge)
    }

    @Test func forgeUsesTheDefaultDarkLayout() {
        for theme in AppTheme.forgeThemes {
            #expect(!isPastelDayTheme(theme), "\(theme)")
            #expect(!isIPhoneGlassTheme(theme), "\(theme)")
            #expect(!isLightAppTheme(theme), "\(theme)")
        }
    }

    @Test func everyForgeVariantIsInThePickerWithItsOwnFire() {
        #expect(AppTheme.forgeThemes.count == 5)
        for theme in AppTheme.forgeThemes {
            #expect(theme.isForge)
            #expect(AppTheme.selectableThemes.contains(theme), "\(theme)")
            #expect(AppTheme.resolvedTheme(for: theme.rawValue) == theme, "\(theme)")
            #expect(ForgeHeat.ramps(theme).heat.count == 5, "\(theme)")
        }
        let primaries = AppTheme.forgeThemes.map { $0.palette.primary }
        #expect(Set(primaries.map { "\($0)" }).count == primaries.count)
        let names = AppTheme.forgeThemes.map { $0.palette.name }
        #expect(Set(names).count == names.count)
        #expect(!AppTheme.original.isForge)
    }

    @Test func otherThemesKeepTheirSystemStatusColors() {
        for theme in AppTheme.allCases where !theme.isForge {
            let palette = theme.palette
            #expect(palette.highlight == .yellow, "\(theme)")
            #expect(palette.danger == .red, "\(theme)")
            #expect(palette.warm == .orange, "\(theme)")
            #expect(palette.info == .blue, "\(theme)")
        }
    }
}
