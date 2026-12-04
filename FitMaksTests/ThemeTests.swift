import SwiftUI
import Testing
@testable import FitMaks

struct ThemeTests {
    @Test func auroraReplacesIPhoneGlassInThePicker() {
        #expect(AppTheme.selectableThemes.contains(.aurora))
        #expect(!AppTheme.selectableThemes.contains(.iphoneGlass))
        #expect(AppTheme.resolvedTheme(for: "iphone_glass") == .aurora)
        #expect(AppTheme.normalizedSelectableID(for: "iphone_glass") == "aurora")
        #expect(AppTheme.resolvedTheme(for: "aurora") == .aurora)
    }

    @Test func auroraUsesTheDefaultDarkLayout() {
        #expect(!isPastelDayTheme(.aurora))
        #expect(!isIPhoneGlassTheme(.aurora))
        #expect(!isLightAppTheme(.aurora))
    }

    @Test func otherThemesKeepTheirSystemStatusColors() {
        for theme in AppTheme.allCases where theme != .aurora {
            let palette = theme.palette
            #expect(palette.highlight == .yellow, "\(theme)")
            #expect(palette.danger == .red, "\(theme)")
            #expect(palette.warm == .orange, "\(theme)")
            #expect(palette.info == .blue, "\(theme)")
        }
    }
}
