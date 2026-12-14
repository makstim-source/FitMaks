import SwiftUI

struct NewEntrySheet: View {
    var onFromFridge: () -> Void
    var onFromMeals: () -> Void
    var onBuildMeal: () -> Void
    var onCamera: () -> Void
    var onLibrary: () -> Void
    var onTypeText: () -> Void
    var onTraining: () -> Void
    var onTypeTraining: () -> Void
    var onFAQ: () -> Void
    var onCancel: () -> Void

    var body: some View {
        let light = isLightAppTheme()

        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("NEW ENTRY")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.appMuted)
                        .tracking(1)
                    Text("Log something")
                        .font(.system(size: 22, weight: .black))
                        .foregroundColor(.appText)
                }
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.appMuted)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.appElevated))
                }
                .buttonStyle(.plain)
            }

            // tiles are coloured by meaning: food in the calories colour, training in the steps colour, help neutral;
            // Camera, the main one, is the CTA tile filled with the main gradient
            newEntrySection("YOUR STUFF", tint: .dataKcal) {
                HStack(spacing: 10) {
                    newEntryButton("From Fridge", icon: "refrigerator.fill", tint: .dataKcal, action: onFromFridge)
                    newEntryButton("From Meals", icon: "fork.knife", tint: .dataKcal, action: onFromMeals)
                    newEntryButton("Build Meal", icon: "link", tint: .dataKcal, action: onBuildMeal)
                }
            }

            newEntrySection("CAPTURE FOOD", tint: .dataKcal) {
                HStack(spacing: 10) {
                    newEntryButton("Camera", icon: "camera.fill", hot: true, action: onCamera)
                    newEntryButton("Library", icon: "photo.on.rectangle", tint: .dataKcal, action: onLibrary)
                    newEntryButton("Type Food", icon: "pencil", tint: .dataKcal, action: onTypeText)
                }
            }

            newEntrySection("TRAINING & HELP", tint: .dataSteps) {
                HStack(spacing: 10) {
                    newEntryButton("Training Screenshot", icon: "dumbbell.fill", tint: .dataSteps, action: onTraining)
                    newEntryButton("Type Training", icon: "pencil.line", tint: .dataSteps, action: onTypeTraining)
                    newEntryButton("F.A.Q.", icon: "questionmark.circle.fill", action: onFAQ)
                }
            }

            Button(action: onCancel) {
                Text("Cancel")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.appElevated)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.appElevated.opacity(light ? 0.985 : 0.975))

                RoundedRectangle(cornerRadius: 28)
                    .fill(themeCardGradient())
                    .opacity(light ? 0.50 : 0.66)

                RoundedRectangle(cornerRadius: 28)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(light ? 0.22 : 0.06),
                                Color.clear,
                                Color.black.opacity(light ? 0.02 : 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(Color.appBorder.opacity(light ? 0.95 : 1.15), lineWidth: 1)
            )
        )
        .shadow(color: themeShadowColor().opacity(0.9), radius: 22, x: 0, y: 14)
    }

    /// `tint`: the data colour of the group (food = calories, training = steps); nil keeps the header neutral.
    private func newEntrySection<Content: View>(_ title: String, tint: Color? = nil, @ViewBuilder content: () -> Content) -> some View {
        let titleColor: Color = tint ?? .appMuted
        let ruleColor: Color = tint?.opacity(0.55) ?? Color.appText.opacity(0.18)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundColor(titleColor)
                    .tracking(1.4)

                // the section rule, in the group's colour
                Capsule()
                    .fill(ruleColor)
                    .frame(width: 58, height: 2)
            }
            .padding(.bottom, 1)

            content()
        }
    }

    /// Tiles are coloured by meaning: `tint` (food = calories, training = steps) colours the icon and washes the
    /// tile; without a tint (help) the tile stays neutral steel. The most used one (`hot`, Camera) is the sheet's
    /// CTA, filled with the main gradient.
    private func newEntryButton(_ title: String, icon: String, hot: Bool = false, tint: Color? = nil, action: @escaping () -> Void) -> some View {
        let light = isLightAppTheme()
        let iconWash: Color = tint?.opacity(light ? 0.16 : 0.22) ?? Color.appText.opacity(light ? 0.06 : 0.09)
        let iconPlate: LinearGradient = hot
            ? themePrimaryButtonGradient()
            : LinearGradient(
                colors: [iconWash, Color.appSurface.opacity(light ? 0.95 : 0.58)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        let iconColor: Color = hot ? .appAccentText : (tint ?? .appText)
        let iconEdge: Color = hot ? Color.clear : (tint?.opacity(0.45) ?? Color.appBorder)
        let iconShadowOpacity: Double = light ? 0.35 : (hot ? 0.8 : 0.5)
        let tileWash: Color = tint?.opacity(light ? 0.08 : 0.12) ?? Color.appText.opacity(light ? 0.03 : 0.04)
        let tileFill = LinearGradient(
            colors: [
                tileWash,
                Color.appSurface.opacity(light ? 0.92 : 0.76),
                Color.appElevated.opacity(light ? 0.98 : 0.88)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        let tileEdge: Color = tint?.opacity(0.35) ?? Color.appBorder.opacity(0.85)
        let topMark: Color = hot ? Color.dataKcal.opacity(0.85) : (tint?.opacity(0.85) ?? Color.appText.opacity(0.16))
        return Button(action: action) {
            VStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(iconPlate)
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(iconColor)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(iconEdge, lineWidth: 1)
                    )
                    .shadow(color: themeShadowColor().opacity(iconShadowOpacity), radius: 9, x: 0, y: 5)

                Text(title)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(tileFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(tileEdge, lineWidth: 1)
                    )
            )
            .overlay(alignment: .top) {
                Capsule()
                    .fill(topMark)
                    .frame(width: 28, height: 2)
                    .offset(y: 1)
            }
            .shadow(color: themeShadowColor().opacity(0.32), radius: 10, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - FAQ Sheet

struct FAQSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let items: [(icon: String, q: String, a: String)] = [
        ("camera.fill", "How do I log food?",
         "Tap the + button and choose Camera or Library. Take a photo of your meal — AI will recognize the food, estimate weight, and calculate calories, protein, carbs, and fat automatically."),
        ("pencil", "Can I log food without a photo?",
         "Yes! Use Type Text and describe what you ate, e.g. \"200g chicken breast and rice\". AI will analyze it the same way."),
        ("refrigerator.fill", "What is the Fridge?",
         "The Fridge stores your favorite foods. When you save a food to the Fridge, you can quickly add it again later without taking a new photo."),
        ("fork.knife", "What are Meals?",
         "Meals are saved recipes — full dishes you eat regularly. Save any analyzed food as a Meal to reuse it with one tap."),
        ("link", "How does Build Meal work?",
         "Build Meal lets you combine items from your Fridge into a custom meal. Select ingredients and adjust portions by grams to create a precise nutritional breakdown."),
        ("dumbbell.fill", "How do I log training?",
         "You can upload a screenshot from your fitness app (Apple Watch, Strava, etc.) or type a description like \"Padel 2 hours\" or \"Gym: bench press 4x10 80kg\"."),
        ("flame.fill", "How are calories calculated?",
         "AI analyzes your food photos using visual recognition. It identifies each ingredient, estimates portions, and calculates macros. You can chat with AI to correct any mistakes."),
        ("leaf.fill", "What are Carbs and Fat targets?",
         "Carbs behave like fuel: rest days keep the cap tighter, while cardio days expand it. Fat is shown as a comfort zone instead of a race to 100%, so you can stay inside a more useful daily range."),
        ("trophy.fill", "How do achievements work?",
         "You earn badges for streaks, consistency, and milestones — like hitting your goals 7 days in a row. Check the Badges section to see your progress."),
        ("camera.fill", "How does Post work?",
         "Tap Post to create a share card of your daily progress, meals, workouts, or achievements. Pick a background, customize the look, and share it to Instagram Stories, friends, or save it.")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("F.A.Q.")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.appMuted)
                        .tracking(1)
                    Text("How to use ShapeForge")
                        .font(.system(size: 22, weight: .black))
                        .foregroundColor(.appText)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.appMuted)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.appElevated))
                }
                .buttonStyle(.plain)
            }
            .padding(20)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        faqRow(icon: item.icon, question: item.q, answer: item.a)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .background(
            LinearGradient(
                colors: [
                    Color.appBackgroundStart,
                    Color.appBackgroundMid.opacity(0.96),
                    Color.appBackgroundEnd
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        )
    }

    /// an info card: neutral icon tile, no colour
    private func faqRow(icon: String, question: String, answer: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.appText)
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(
                                LinearGradient(
                                    colors: [Color.appText.opacity(0.10), Color.appText.opacity(0.04)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
                Text(question)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.appText)
            }
            Text(answer)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.appText.opacity(0.78))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.appSurface,
                            Color.appElevated.opacity(0.92)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
        )
        .shadow(color: Color.appElevated, radius: 10, x: 0, y: 6)
    }
}
