import SwiftUI

struct HomeFoodRow: View {
    var entry: FoodEntry
    @State private var thumbnail: UIImage?

    var body: some View {
        if AppTheme.current.isForge { forgeBody } else { standardBody }
    }

    @ViewBuilder private var standardBody: some View {
        HStack(spacing: 10) {
            if let image = thumbnail {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder, lineWidth: 1))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.appText.opacity(0.06))
                    Image(systemName: "fork.knife")
                        .font(.system(size: 15))
                        .foregroundColor(.appMuted)
                }
                .frame(width: 50, height: 50)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(shortFoodName(entry.name))
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.appText)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                HStack(spacing: 6) {
                    macroLabel("\(Int(entry.calories))", systemName: "flame.fill", color: .dataKcal)
                    macroLabel("\(Int(entry.protein))g", systemName: "drop.fill", color: .dataProtein)
                    macroLabel("\(Int(entry.carbs))g", systemName: "leaf.fill", color: .dataCarbs)
                    macroLabel("\(Int(entry.fat))g", systemName: "circle.inset.filled", color: .dataFat)
                }
                .font(.system(size: 10, weight: .heavy))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.appMuted.opacity(0.5))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.appSurface)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
        )
        .task(id: entry.id) {
            let id = entry.id.uuidString
            ImageCache.shared.loadThumbnailAsync(for: id, data: { [entry] in entry.imageData.isEmpty ? nil : entry.imageData }, size: 50) { thumb in
                self.thumbnail = thumb
            }
        }
    }

    /// a number with its metric icon: the colour sits on the icon, the number is text
    private func macroLabel(_ text: String, systemName: String, color: Color) -> some View {
        Label {
            Text(text)
                .foregroundColor(.appText.opacity(0.78))
        } icon: {
            Image(systemName: systemName)
                .foregroundColor(color)
        }
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct HomeTrainingRow: View {
    var entry: TrainingEntry
    @State private var thumbnail: UIImage?

    var body: some View {
        if AppTheme.current.isForge { forgeBody } else { standardBody }
    }

    @ViewBuilder private var standardBody: some View {
        HStack(spacing: 10) {
            if let image = thumbnail {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.appText.opacity(0.06))
                    Image(systemName: "figure.run")
                        .foregroundColor(.appMuted)
                }
                .frame(width: 56, height: 56)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name)
                    .font(.subheadline)
                    .fontWeight(.heavy)
                    .foregroundColor(.appText)
                    .lineLimit(2)

                // burned kcal is activity: its flame carries the activity colour, the details are muted text
                Label {
                    Text(trainingSummary)
                } icon: {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.dataSteps)
                }
                .font(.caption.bold())
                .foregroundColor(.appMuted)
                .lineLimit(1)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.appMuted.opacity(0.5))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.appSurface)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
        )
        .task(id: entry.id) {
            let id = entry.id.uuidString
            ImageCache.shared.loadThumbnailAsync(for: id, data: { [entry] in entry.imageData }, size: 56) { thumb in
                self.thumbnail = thumb
            }
        }
    }

    private var trainingSummary: String {
        let stepsText = (entry.steps ?? 0) > 0 ? " · \(Int(entry.steps ?? 0)) steps" : ""
        let tonnageText = (entry.tonnageKg ?? 0) > 0 ? " · \(Int(entry.tonnageKg ?? 0)) kg" : ""
        return "\(Int(entry.caloriesBurned)) kcal burned\(stepsText)\(tonnageText) · \(entry.duration)"
    }
}

struct TrainingDetailOverlay: View {
    var entry: TrainingEntry
    var onShare: (() -> Void)? = nil
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.name)
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(.appText)
                    if !entry.duration.isEmpty {
                        Text(entry.duration)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.appMuted)
                    }
                }
                Spacer()
                if let onShare {
                    // a secondary action: neutral, no glow
                    Button(action: onShare) {
                        Label("Post", systemImage: "camera.fill")
                            .font(.system(size: 12, weight: .black))
                            .foregroundColor(.appText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.appSurface))
                            .overlay(Capsule().stroke(Color.appBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Button(action: onDone) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.appMuted)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 14)

            ScrollView {
                VStack(spacing: 14) {
                    // burned kcal, steps and lifted weight are all activity: one activity colour on their icons
                    HStack(spacing: 10) {
                        trainingMetric(value: "\(Int(entry.caloriesBurned))", unit: "kcal", icon: "flame.fill", color: .dataSteps)
                        if let steps = entry.steps, steps > 0 {
                            trainingMetric(value: "\(Int(steps))", unit: "steps", icon: "figure.walk", color: .dataSteps)
                        }
                        if let tonnage = entry.tonnageKg, tonnage > 0 {
                            trainingMetric(value: "\(Int(tonnage))", unit: "kg", icon: "dumbbell.fill", color: .dataSteps)
                        }
                    }

                    if let summary = entry.aiSummary, !summary.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("AI Summary", systemImage: "sparkles")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundColor(.appMuted)

                            Text(summary)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.appText.opacity(0.85))
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.appSurface)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
                        )
                    }

                    if let image = entry.uiImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder.opacity(0.3), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.appElevated)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.appBorder, lineWidth: 1))
        )
        .padding(.horizontal, 20)
        .frame(maxHeight: UIScreen.main.bounds.height * 0.7)
    }

    private func trainingMetric(value: String, unit: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(color)

            Text(value)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.appText)

            if !unit.isEmpty {
                Text(unit)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.appSurface)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
        )
    }
}

struct HomeProcessingRow: View {
    var item: ProcessingItem

    @State private var progress: Double = 0.0
    @State private var stageIndex: Int = 0

    private var stages: [(String, Double)] {
        if item.statusTitle != nil {
            return []
        }
        if item.textPrompt != nil {
            return item.isTraining
                ? [("Reading input...", 0.40), ("Analyzing workout...", 0.75), ("Calculating calories burned...", 0.95)]
                : [("Reading input...", 0.40), ("Analyzing nutrition...", 0.75), ("Calculating calories...", 0.95)]
        }
        return item.isTraining
            ? [("Analyzing image...", 0.35), ("Analyzing workout...", 0.70), ("Calculating calories burned...", 0.95)]
            : [("Analyzing image...", 0.35), ("Analyzing food...", 0.70), ("Calculating calories...", 0.95)]
    }

    /// analysis progress is a status, not data: neutral in every theme
    private var color: Color { .appText }

    var body: some View {
        HStack(spacing: 13) {
            circularThumbnail
            labelStack
            Spacer()
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.appSurface)
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
        )
        .task(id: item.id) {
            await animateProgress()
        }
    }

    @ViewBuilder
    private var circularThumbnail: some View {
        ZStack {
            if let firstImage = item.images.first {
                Image(uiImage: firstImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                if item.statusTitle == nil {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.appBackgroundStart.opacity(0.45))
                        .frame(width: 56, height: 56)
                }
            }

            if item.statusTitle == nil {
                Circle()
                    .stroke(color.opacity(0.18), lineWidth: 3.5)
                    .frame(width: 46, height: 46)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(color, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .frame(width: 46, height: 46)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.4), value: progress)

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 11, weight: .black))
                    .foregroundColor(.appText)
            }
        }
        .frame(width: 56, height: 56)
    }

    private var labelStack: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let title = item.statusTitle {
                Text(title)
                    .font(.subheadline.weight(.heavy))
                    .foregroundColor(.appText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                ProgressView().tint(color).scaleEffect(0.8)
            } else {
                Text(stages[safe: stageIndex]?.0 ?? "Analyzing...")
                    .font(.subheadline.weight(.heavy))
                    .foregroundColor(.appText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .id(stageIndex)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .animation(.easeInOut(duration: 0.3), value: stageIndex)

                Text("Results will appear when analysis is complete")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.appMuted)
                    .lineLimit(2)
            }
        }
    }

    private func animateProgress() async {
        guard item.statusTitle == nil else { return }
        let allStages = stages
        guard !allStages.isEmpty else { return }

        for (index, (_, target)) in allStages.enumerated() {
            withAnimation(.easeInOut(duration: 0.25)) { stageIndex = index }

            let start = progress
            let steps = 25
            let increment = (target - start) / Double(steps)
            let delay: UInt64 = index == allStages.count - 1 ? 180_000_000 : 120_000_000

            for _ in 0..<steps {
                try? await Task.sleep(nanoseconds: delay)
                if !Task.isCancelled { progress = min(progress + increment, target) }
            }

            if index < allStages.count - 1 {
                try? await Task.sleep(nanoseconds: 400_000_000)
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}


// MARK: - Forge rows: one list on one plate, hairlines between rows, calories set like a price on the right

private struct ForgeMacroTag: View {
    var systemName: String
    var value: Double
    var color: Color

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: systemName)
                .font(.system(size: 8, weight: .black))
                .foregroundColor(color)
            Text("\(Int(value))g")
                .font(.system(size: 10, weight: .heavy))
                .monospacedDigit()
                .foregroundColor(.appText.opacity(0.72))
        }
    }
}

private struct ForgeRowFigure: View {
    var value: String
    var color: Color

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(value)
                .font(.system(size: 19, weight: .black))
                .monospacedDigit()
                .foregroundColor(color)
            Text("KCAL")
                .font(.system(size: 7, weight: .heavy))
                .tracking(0.9)
                .foregroundColor(.appMuted)
        }
    }
}

extension HomeFoodRow {
    fileprivate var forgeBody: some View {
        HStack(spacing: 12) {
            Group {
                if let image = thumbnail {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        Color.appSurface
                        Image(systemName: "fork.knife")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.appMuted)
                    }
                }
            }
            .frame(width: 46, height: 46)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appBorder, lineWidth: 1))

            VStack(alignment: .leading, spacing: 5) {
                Text(shortFoodName(entry.name, maxChars: 26))
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.appText)
                    .lineLimit(1)

                HStack(spacing: 9) {
                    ForgeMacroTag(systemName: "drop.fill", value: entry.protein, color: .dataProtein)
                    ForgeMacroTag(systemName: "leaf.fill", value: entry.carbs, color: .dataCarbs)
                    ForgeMacroTag(systemName: "circle.inset.filled", value: entry.fat, color: .dataFat)
                }
            }

            Spacer(minLength: 6)

            ForgeRowFigure(value: "\(Int(entry.calories))", color: .dataKcal)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.appBorder).frame(height: 1)
        }
        .task(id: entry.id) {
            let id = entry.id.uuidString
            ImageCache.shared.loadThumbnailAsync(for: id, data: { [entry] in entry.imageData.isEmpty ? nil : entry.imageData }, size: 50) { thumb in
                self.thumbnail = thumb
            }
        }
    }
}

extension HomeTrainingRow {
    fileprivate var forgeBody: some View {
        HStack(spacing: 12) {
            Group {
                if let image = thumbnail {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        Color.appSurface
                        Color.dataSteps.opacity(0.14)
                        Image(systemName: "figure.run")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.dataSteps)
                    }
                }
            }
            .frame(width: 46, height: 46)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appBorder, lineWidth: 1))

            VStack(alignment: .leading, spacing: 5) {
                Text(entry.name)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.appText)
                    .lineLimit(1)

                Text(forgeDetails)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            ForgeRowFigure(value: "\u{2212}\(Int(entry.caloriesBurned))", color: .dataSteps)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.appBorder).frame(height: 1)
        }
        .task(id: entry.id) {
            let id = entry.id.uuidString
            ImageCache.shared.loadThumbnailAsync(for: id, data: { [entry] in entry.imageData }, size: 56) { thumb in
                self.thumbnail = thumb
            }
        }
    }

    private var forgeDetails: String {
        var parts = ["WORKOUT", entry.duration.uppercased()]
        if let steps = entry.steps, steps > 0 { parts.append("\(Int(steps)) STEPS") }
        if let tonnage = entry.tonnageKg, tonnage > 0 { parts.append("\(Int(tonnage)) KG") }
        return parts.joined(separator: " · ")
    }
}

