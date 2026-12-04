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
        #expect(!isPastelDayTheme(.forge))
        #expect(!isIPhoneGlassTheme(.forge))
        #expect(!isLightAppTheme(.forge))
    }

    @Test func otherThemesKeepTheirSystemStatusColors() {
        for theme in AppTheme.allCases where theme != .forge {
            let palette = theme.palette
            #expect(palette.highlight == .yellow, "\(theme)")
            #expect(palette.danger == .red, "\(theme)")
            #expect(palette.warm == .orange, "\(theme)")
            #expect(palette.info == .blue, "\(theme)")
        }
    }
}
