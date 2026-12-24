import SwiftUI
import SwiftData

@main
struct FitMaksApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("hasSeenSignIn") private var hasSeenSignIn = false
    @AppStorage(AppTheme.storageKey) private var selectedThemeID = AppTheme.defaultID
    @State private var isShowingLaunchSplash = true

    let modelContainer: ModelContainer

    init() {
        modelContainer = Self.makeContainer()

        ICloudSettingsSync.startObserving()
        ICloudSettingsSync.pullFromICloud()
        _ = DailyReminderManager.shared
    }

    private var selectedTheme: AppTheme {
        AppTheme.resolvedTheme(for: selectedThemeID)
    }

    private var rootViewIdentity: String {
        if !hasSeenSignIn || !hasCompletedOnboarding {
            return "setup-flow"
        }
        return selectedTheme.id
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                Group {
                    if DataEraser.shared.isErasing {
                        ErasingDataView()
                            .transition(.opacity)
                    } else if !hasSeenSignIn {
                        SignInView {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                                hasSeenSignIn = true
                                ICloudSettingsSync.pullFromICloud()
                            }
                        }
                        .transition(.opacity)
                    } else if !hasCompletedOnboarding {
                        OnboardingView {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                                hasCompletedOnboarding = true
                                ICloudSettingsSync.pushToICloud()
                            }
                        }
                        .transition(.opacity)
                    } else {
                        HomeRootView()
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    }
                }

                if isShowingLaunchSplash {
                    LaunchSplashView(theme: selectedTheme)
                        .transition(.opacity.combined(with: .scale(scale: 1.02)))
                        .zIndex(10)
                }
            }
            .id(rootViewIdentity)
            .preferredColorScheme(selectedTheme.palette.preferredScheme)
            .onOpenURL { url in
                // a ShapeForge data file opened from Files, Telegram or Mail
                guard url.isFileURL else { return }
                DataImportInbox.shared.pending = DataImportRequest(url: url)
            }
            .task {
                // prices come from the App Store in their own time (up to seven seconds without an answer): the diary
                // does not wait for them. What the person already bought is read when the manager is created.
                Task { await SubscriptionManager.shared.loadProducts() }
                guard isShowingLaunchSplash else { return }
                try? await Task.sleep(nanoseconds: 350_000_000)
                withAnimation(.easeInOut(duration: 0.42)) {
                    isShowingLaunchSplash = false
                }
            }
        }
        .modelContainer(modelContainer)
    }

    private static func makeContainer() -> ModelContainer {
        let cloudConfig = ModelConfiguration(
            cloudKitDatabase: .private("iCloud.MaksTim.FitMaks")
        )
        if let container = try? ModelContainer(
            for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self,
                 DailySetup.self, BodyMetricEntry.self, SavedRecipe.self,
                 ShoppingItem.self,
            configurations: cloudConfig
        ) {
            return container
        }
        if let container = try? ModelContainer(
            for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self,
                 DailySetup.self, BodyMetricEntry.self, SavedRecipe.self,
                 ShoppingItem.self
        ) {
            return container
        }
        do {
            return try ModelContainer(
                for: FoodEntry.self, FavoriteFood.self, TrainingEntry.self,
                     DailySetup.self, BodyMetricEntry.self, SavedRecipe.self,
                     ShoppingItem.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
        } catch {
            fatalError("Failed to create even an in-memory ModelContainer: \(error)")
        }
    }
}

private struct LaunchSplashView: View {
    var theme: AppTheme

    @State private var pulse = false
    @State private var shimmer = false

    private var palette: AppPalette { theme.palette }

    var body: some View {
        ZStack {
            themeBackground(theme)

            VStack(spacing: 22) {
                ZStack {
                    RoundedRectangle(cornerRadius: 42)
                        .fill(
                            LinearGradient(
                                colors: [
                                    palette.primary.opacity(0.23),
                                    palette.surface,
                                    palette.elevated
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 144, height: 144)
                        .rotationEffect(.degrees(pulse ? -4 : 4))
                        .shadow(color: palette.primary.opacity(pulse ? 0.45 : 0.22), radius: pulse ? 30 : 18, x: 0, y: 14)

                    Image(systemName: "sparkles")
                        .font(.system(size: 52, weight: .black))
                        .foregroundColor(palette.primary)
                        .scaleEffect(pulse ? 1.08 : 0.94)
                        .shadow(color: palette.primary.opacity(0.7), radius: pulse ? 18 : 9)
                }

                VStack(spacing: 8) {
                    Text("ShapeForge")
                        .font(.system(size: 34, weight: .black))
                        .foregroundColor(palette.text)
                        .tracking(1.2)

                    Text("AI-powered discipline.")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(palette.muted)
                        .tracking(1.6)
                        .textCase(.uppercase)
                }

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.surface)
                        .frame(width: 156, height: 7)

                    Capsule()
                        .fill(themePrimaryButtonGradient(theme))
                        .frame(width: 58, height: 7)
                        .offset(x: shimmer ? 98 : 0)
                }
                .clipShape(Capsule())
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
    }
}

private struct OnboardingView: View {
    var onComplete: () -> Void

    @AppStorage("userGender") private var gender: String = "Male"
    @AppStorage("userAge") private var age: Int = 30
    @AppStorage("userWeight") private var weight: Double = 80.0
    @AppStorage("userHeight") private var height: Double = 180.0
    @AppStorage("userGoal") private var goal: String = "Lose Weight"
    @AppStorage("userActivity") private var activityLevel: String = "Moderate"
    @AppStorage("useCustomGoals") private var useCustomGoals: Bool = false
    @AppStorage(AppTheme.storageKey) private var selectedThemeID = AppTheme.defaultID

    @State private var page = 0

    private let introPages: [OnboardingPage] = [
        OnboardingPage(
            eyebrow: "ShapeForge",
            title: "LOG YOUR DAY",
            subtitle: "Just snap your food or upload a workout screenshot.",
            systemName: "sparkles"
        ),
        OnboardingPage(
            eyebrow: "ShapeForge",
            title: "AI DOES THE BORING PART.",
            subtitle: "AI detects items, estimates calories and protein.",
            systemName: "camera.macro"
        ),
        OnboardingPage(
            eyebrow: "ShapeForge",
            title: "CONSISTENCY WINS.",
            subtitle: "Close your targets, build streaks, and unlock achievements.",
            systemName: "flame.fill"
        )
    ]

    private let goalOptions: [(title: String, subtitle: String, key: String)] = [
        ("Cut", "Lose fat", "Lose Weight"),
        ("Recomp", "Lean + muscle", "Recomp"),
        ("Maintain", "Hold shape", "Maintain"),
        ("Build", "Gain muscle", "Build Muscle")
    ]

    private let activityOptions: [ActivityOption] = [
        ActivityOption(key: "Sedentary", title: "Desk job", subtitle: "Mostly sitting"),
        ActivityOption(key: "Light", title: "On your feet", subtitle: "Retail, teaching"),
        ActivityOption(key: "Moderate", title: "Active lifestyle", subtitle: "Walking + errands"),
        ActivityOption(key: "Active", title: "Physical job", subtitle: "Construction, warehouse")
    ]

    private var selectedTheme: AppTheme {
        AppTheme.resolvedTheme(for: selectedThemeID)
    }

    private var pageCount: Int { introPages.count + 3 }
    private var bodySetupPageIndex: Int { introPages.count }
    private var goalSetupPageIndex: Int { introPages.count + 1 }
    private var themeSetupPageIndex: Int { introPages.count + 2 }

    private var recommendedCalories: Double {
        NutritionCalculator.recommendedCalories(
            gender: gender,
            age: age,
            weight: weight,
            height: height,
            activityLevel: activityLevel,
            goal: goal
        )
    }

    private var recommendedProtein: Double {
        NutritionCalculator.recommendedProtein(weight: weight, goal: goal)
    }

    var body: some View {
        ZStack {
            onboardingBackground

            VStack(spacing: 0) {
                HStack {
                    Text("ShapeForge")
                        .font(.system(size: 15, weight: .black))
                        .foregroundColor(.appText)
                        .tracking(1.4)

                    Spacer()

                    Button("Skip") {
                        useCustomGoals = false
                        onComplete()
                    }
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.appMuted)
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)

                TabView(selection: $page) {
                    ForEach(0..<pageCount, id: \.self) { index in
                        onboardingContent(for: index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                VStack(spacing: 14) {
                    HStack(spacing: 7) {
                        ForEach(0..<pageCount, id: \.self) { index in
                            Capsule()
                                .fill(index == page ? Color.appSelected : Color.appText.opacity(0.14))
                                .frame(width: index == page ? 24 : 7, height: 7)
                                .animation(.spring(response: 0.32, dampingFraction: 0.8), value: page)
                        }
                    }

                    Button(action: primaryAction) {
                        HStack {
                            Text(primaryButtonTitle)
                                .font(.system(size: 17, weight: .black))

                            Image(systemName: page == pageCount - 1 ? "checkmark" : "arrow.right")
                                .font(.system(size: 15, weight: .black))
                        }
                        .foregroundColor(.appAccentText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            // the screen's one main action: the CTA in every theme
                            Capsule()
                                .fill(themePrimaryButtonGradient())
                                .shadow(color: themeShadowColor().opacity(0.6), radius: 18, x: 0, y: 8)
                        )
                    }
                    .buttonStyle(.plain)

                    Text(page < introPages.count
                         ? "You can change anything later."
                         : page == themeSetupPageIndex
                         ? "This is just the visual mood. You can switch themes later in Profile."
                         : "Tip: AI nutrition is an estimate. If something looks off, tap the food card and correct it.")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.appMuted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .padding(.horizontal, 10)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 22)
            }
        }
    }

    private var primaryButtonTitle: String {
        if page == pageCount - 1 {
            return "Start with \(selectedTheme.palette.name)"
        }
        return "Next"
    }

    // no coloured glows: colour is for data and the one main button
    private var onboardingBackground: some View {
        LinearGradient(colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }

    @ViewBuilder
    private func onboardingContent(for index: Int) -> some View {
        if index < introPages.count {
            onboardingPage(introPages[index])
        } else if index == bodySetupPageIndex {
            bodySetupPage
        } else if index == goalSetupPageIndex {
            goalSetupPage
        } else {
            themeSetupPage
        }
    }

    private func onboardingPage(_ item: OnboardingPage) -> some View {
        VStack(spacing: 18) {
            Spacer(minLength: 8)

            ZStack {
                RoundedRectangle(cornerRadius: 44)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.appText.opacity(0.08),
                                Color.appSurface,
                                Color.appElevated
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 188, height: 188)
                    .rotationEffect(.degrees(-6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 44)
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
                    .shadow(color: themeShadowColor().opacity(0.6), radius: 30, x: 0, y: 18)

                Image(systemName: item.systemName)
                    .font(.system(size: 62, weight: .black))
                    .foregroundColor(.appText)
            }

            VStack(spacing: 9) {
                Text(item.eyebrow)
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .tracking(1.2)
                    .multilineTextAlignment(.center)

                Text(item.title)
                    .font(.system(size: 29, weight: .black))
                    .foregroundColor(.appText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.76)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(0)

                Text(item.subtitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.appMuted)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 18)
            }

            Spacer(minLength: 10)
        }
        .padding(.horizontal, 20)
    }

    private func primaryAction() {
        if page == pageCount - 1 {
            useCustomGoals = false
            onComplete()
        } else {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                page += 1
            }
        }
    }

    private var themeSetupPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                setupHeader(
                    eyebrow: "FINAL TOUCH",
                    title: "Choose your launch look.",
                    subtitle: "Pick how ShapeForge should feel on day one. You can always change it later.",
                    systemName: "paintpalette.fill"
                )

                ThemePickerGrid(selectedThemeID: $selectedThemeID)

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(selectedTheme.palette.name)
                                .font(.system(size: 22, weight: .black))
                                .foregroundColor(.appText)

                            Text(selectedTheme.palette.subtitle)
                                .font(.caption)
                                .fontWeight(.heavy)
                                .foregroundColor(.appMuted)
                        }

                        Spacer()

                        HStack(spacing: -5) {
                            onboardingSwatch(selectedTheme.palette.primary)
                            onboardingSwatch(selectedTheme.palette.secondary)
                            onboardingSwatch(selectedTheme.palette.action)
                        }
                    }

                    Text(selectedTheme.palette.description)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.appMuted)
                        .lineSpacing(3)

                    HStack(spacing: 9) {
                        onboardingThemePreviewMetric(title: "Calories", value: "640", color: .dataKcal)
                        onboardingThemePreviewMetric(title: "Protein", value: "142g", color: .dataProtein)
                        onboardingThemePreviewMetric(title: "Streak", value: "3", color: .appMuted)
                    }
                }
                .padding(17)
                .background(
                    RoundedRectangle(cornerRadius: 26)
                        .fill(themeCardGradient(selectedTheme))
                        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.appBorder, lineWidth: 1))
                )
                .shadow(color: themeShadowColor(selectedTheme), radius: 18, x: 0, y: 10)

                VStack(alignment: .leading, spacing: 10) {
                    Text("You’re ready.")
                        .font(.system(size: 18, weight: .black))
                        .foregroundColor(.appText)

                    Text("Your goals are set, your starting data is in, and \(selectedTheme.palette.name) will be your default look.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.appMuted)
                        .lineSpacing(3)

                    HStack(spacing: 8) {
                        themeFinishPill("Goals set")
                        themeFinishPill("Theme chosen")
                        themeFinishPill("Ready to log")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 22).fill(Color.appSurface))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
    }

    private var bodySetupPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                setupHeader(
                    eyebrow: "YOUR STARTING POINT",
                    title: "Set your body data.",
                    subtitle: "ShapeForge uses this to calculate calories and protein before your first scan.",
                    systemName: "person.crop.circle.badge.checkmark"
                )

                HStack(spacing: 10) {
                    setupChoiceButton(title: "Male", subtitle: "Formula", isSelected: gender == "Male") {
                        gender = "Male"
                    }
                    setupChoiceButton(title: "Female", subtitle: "Formula", isSelected: gender == "Female") {
                        gender = "Female"
                    }
                }

                onboardingSlider(title: "Age", value: Binding(
                    get: { Double(age) },
                    set: { age = Int($0.rounded()) }
                ), range: 16...80, step: 1, valueText: "\(age)y")

                onboardingSlider(title: "Weight", value: $weight, range: 40...160, step: 0.5, valueText: "\(String(format: "%.1f", weight))kg")

                onboardingSlider(title: "Height", value: $height, range: 140...220, step: 1, valueText: "\(Int(height.rounded()))cm")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
    }

    private var goalSetupPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                setupHeader(
                    eyebrow: "FIRST TARGETS",
                    title: "Choose your goal.",
                    subtitle: "We will calculate a starting target. You can change it anytime in Profile.",
                    systemName: "target"
                )

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(goalOptions, id: \.key) { option in
                        setupChoiceButton(title: option.title, subtitle: option.subtitle, isSelected: goal == option.key) {
                            goal = option.key
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Normal week")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(.appMuted)
                        .tracking(0.8)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                        ForEach(activityOptions) { option in
                            setupChoiceButton(title: option.title, subtitle: option.subtitle, isSelected: activityLevel == option.key) {
                                activityLevel = option.key
                            }
                        }
                    }
                }

                liveTargetPreview
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
    }

    // section headers are neutral (colour means data)
    private func setupHeader(eyebrow: String, title: String, subtitle: String, systemName: String) -> some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 34)
                    .fill(
                        LinearGradient(
                            colors: [Color.appText.opacity(0.08), Color.appSurface, Color.appElevated],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 112, height: 112)
                    .rotationEffect(.degrees(-5))
                    .overlay(RoundedRectangle(cornerRadius: 34).stroke(Color.appBorder, lineWidth: 1))

                Image(systemName: systemName)
                    .font(.system(size: 42, weight: .black))
                    .foregroundColor(.appText)
            }

            VStack(spacing: 7) {
                Text(eyebrow)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .tracking(1.2)

                Text(title)
                    .font(.system(size: 27, weight: .black))
                    .foregroundColor(.appText)
                    .multilineTextAlignment(.center)

                Text(subtitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.appMuted)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
        }
    }

    // a chosen option is filled with the theme gradient and carries the dark accent text, the rest stay muted
    private func setupChoiceButton(title: String, subtitle: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .black))
                    .foregroundColor(isSelected ? .appOnSelected : .appMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(subtitle)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(isSelected ? Color.appOnSelected.opacity(0.72) : .appMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(13)
            .selectionFill(isSelected, cornerRadius: 19)
        }
        .buttonStyle(.plain)
    }

    private func onboardingSlider(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        valueText: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .tracking(0.8)

                Spacer()

                Text(valueText)
                    .font(.system(size: 18, weight: .black))
                    .foregroundColor(.appText)
            }

            // the chosen amount reads like any chosen control: the theme's main colour
            Slider(value: value, in: range, step: step)
                .tint(Color.appSelected)
        }
        .padding(15)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.appSurface))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
    }

    private var liveTargetPreview: some View {
        HStack(spacing: 10) {
            onboardingTargetCard(title: "Calories", value: "\(Int(recommendedCalories))", unit: "kcal", color: .dataKcal)
            onboardingTargetCard(title: "Protein", value: "\(Int(recommendedProtein))", unit: "g", color: .dataProtein)
        }
    }

    private func onboardingTargetCard(title: String, value: String, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            // the metric's colour on its small label; the number itself stays text-coloured
            Text(title.uppercased())
                .font(.system(size: 9, weight: .heavy))
                .foregroundColor(color)
                .tracking(0.8)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 26, weight: .black))
                    .foregroundColor(.appText)

                Text(unit)
                    .font(.caption)
                    .fontWeight(.heavy)
                    .foregroundColor(.appMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.appSurface))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
    }

    private func onboardingThemePreviewMetric(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 8, weight: .heavy))
                .foregroundColor(color)
                .tracking(0.6)

            Text(value)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.appText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 17).fill(themeChromeGradient(selectedTheme)))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.appBorder, lineWidth: 1))
    }

    private func onboardingSwatch(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 28, height: 28)
            .overlay(Circle().stroke(Color.appText.opacity(0.22), lineWidth: 1))
    }

    // status chips, not data: neutral
    private func themeFinishPill(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .heavy))
            .foregroundColor(.appText)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(Color.appText.opacity(0.10))
                    .overlay(
                        Capsule()
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
            )
    }
}

private struct OnboardingPage {
    let eyebrow: String
    let title: String
    let subtitle: String
    let systemName: String
}
