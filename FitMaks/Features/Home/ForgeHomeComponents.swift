import SwiftUI

// Forge home: one hero instead of three equal rings. Calories sit in a large forge gauge whose
// arc heats up towards the goal; protein and steps are bars of metal heating up as they fill.

struct ForgeHeroRow: View {
    var caloriesValue: String
    var caloriesLabel: String
    var caloriesTarget: Double
    var caloriesProgress: Double
    var caloriesOver: Bool

    var protein: Double
    var proteinTarget: Double

    var steps: Double
    var stepsTarget: Double

    var onCalories: () -> Void
    var onProtein: () -> Void
    var onSteps: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            ForgeCalorieGauge(
                value: caloriesValue,
                label: caloriesLabel,
                target: caloriesTarget,
                progress: caloriesProgress,
                isOver: caloriesOver
            )
            .contentShape(Rectangle())
            .onTapGesture(perform: onCalories)
            .accessibilityIdentifier("metric_Calories")

            VStack(spacing: 8) {
                ForgeHeatBar(
                    title: "PROTEIN",
                    systemName: "drop.fill",
                    value: "\(Int(protein))",
                    unit: "/ \(Int(proteinTarget))g",
                    progress: protein / max(proteinTarget, 1),
                    ramp: ForgeHeat.temper,
                    tint: .dataProtein
                )
                .contentShape(Rectangle())
                .onTapGesture(perform: onProtein)
                .accessibilityIdentifier("metric_Protein")

                ForgeHeatBar(
                    title: "STEPS",
                    systemName: "shoeprints.fill",
                    value: ForgeFormat.thousands(steps),
                    unit: "/ \(ForgeFormat.short(stepsTarget))",
                    progress: steps / max(stepsTarget, 1),
                    ramp: ForgeHeat.patina,
                    tint: .dataSteps
                )
                .contentShape(Rectangle())
                .onTapGesture(perform: onSteps)
                .accessibilityIdentifier("metric_Steps")
            }
        }
    }
}

struct ForgeCalorieGauge: View {
    var value: String
    var label: String
    var target: Double
    var progress: Double
    var isOver: Bool

    private let sweep: Double = 270          // degrees of the open gauge
    private let start: Double = 135          // bottom-left, clockwise to bottom-right
    private let lineWidth: CGFloat = 13

    var body: some View {
        let p = min(max(progress, 0), 1)
        let fraction = CGFloat(sweep / 360)

        ZStack {
            // track
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Color.appText.opacity(0.08), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(start))

            // ticks every 10%, like a furnace gauge
            ForEach(0...10, id: \.self) { index in
                Capsule()
                    .fill(Color.appMuted.opacity(index % 5 == 0 ? 0.55 : 0.25))
                    .frame(width: index % 5 == 0 ? 9 : 5, height: 2)
                    .offset(x: 80)
                    .rotationEffect(.degrees(start + sweep * Double(index) / 10))
            }

            // the hot arc: the ramp is fixed along the gauge, so the tip is as hot as the day is full
            Circle()
                .trim(from: 0, to: CGFloat(p) * fraction)
                .stroke(
                    isOver
                        ? AnyShapeStyle(Color.dataOver)
                        : AnyShapeStyle(AngularGradient(colors: ForgeHeat.heat, center: .center, startAngle: .degrees(0), endAngle: .degrees(sweep))),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(start))
                .shadow(color: (isOver ? Color.dataOver : Color.dataKcal).opacity(0.55), radius: 10)

            // white-hot tip
            if p > 0.02 && !isOver {
                Circle()
                    .fill(ForgeHeat.heat[4])
                    .frame(width: 7, height: 7)
                    .shadow(color: Color.dataKcal.opacity(0.9), radius: 6)
                    .offset(x: 68)
                    .rotationEffect(.degrees(start + sweep * p))
            }

            VStack(spacing: 1) {
                Image(systemName: isOver ? "exclamationmark.triangle.fill" : "flame.fill")
                    .font(.system(size: 13, weight: .black))
                    .foregroundColor(isOver ? .dataOver : .dataKcal)
                    .padding(.bottom, 2)

                Text(value)
                    .font(.system(size: 40, weight: .black))
                    .monospacedDigit()
                    .foregroundColor(.appText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Text(label.uppercased())
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(1.2)
                    .foregroundColor(isOver ? .dataOver : .dataKcal)

                Text("of \(ForgeFormat.thousands(target)) kcal")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.appMuted)
                    .padding(.top, 1)
            }
            .padding(.horizontal, 14)
            .offset(y: 4)
        }
        .frame(width: 136, height: 136)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity)
    }
}

struct ForgeHeatBar: View {
    var title: String
    var systemName: String
    var value: String
    var unit: String
    var progress: Double
    var ramp: [Color]
    var tint: Color

    var body: some View {
        let p = CGFloat(min(max(progress, 0), 1))

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: systemName)
                    .font(.system(size: 9, weight: .black))
                    .foregroundColor(tint)
                Text(title)
                    .font(.system(size: 8, weight: .heavy))
                    .tracking(0.9)
                    .foregroundColor(tint)
                Spacer(minLength: 4)
                Text("\(Int((p * 100).rounded()))%")
                    .font(.system(size: 9, weight: .heavy))
                    .monospacedDigit()
                    .foregroundColor(tint)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 24, weight: .black))
                    .monospacedDigit()
                    .foregroundColor(.appText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(unit)
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .lineLimit(1)
            }

            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.appElevated)

                    // the ramp spans the whole bar and is uncovered as it fills: a fuller bar ends hotter
                    Capsule()
                        .fill(LinearGradient(colors: ramp, startPoint: .leading, endPoint: .trailing))
                        .frame(width: width)
                        .mask(alignment: .leading) {
                            Capsule().frame(width: max(width * p, p > 0 ? 9 : 0))
                        }
                        .shadow(color: tint.opacity(0.7), radius: 8)
                }
            }
            .frame(height: 9)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(ForgeMetricPlate(tint: tint))
    }
}

/// The plate under one metric: steel washed with that metric's own colour from the top corner, edged in it.
struct ForgeMetricPlate: View {
    var tint: Color
    var cornerRadius: CGFloat = 16

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(LinearGradient(colors: [Color.appSurface, Color.appElevated], startPoint: .top, endPoint: .bottom))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(LinearGradient(colors: [tint.opacity(0.20), tint.opacity(0.05), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(LinearGradient(colors: [tint.opacity(0.55), tint.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            )
    }
}

/// A segment of a Forge segmented control (day mode on Home, tabs in My Food). Selection is not data, so it is neutral
/// in every theme: the chosen segment is white on a faint white plate, the rest grey.
struct ForgeModeLabel: View {
    var systemName: String
    var title: String
    /// kept so existing call sites compile; a selected segment no longer takes a colour
    var accent: Color = .appText
    var isSelected: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemName)
                .font(.system(size: 10, weight: .black))
                .foregroundColor(isSelected ? .appText : .appMuted)
            Text(title.uppercased())
                .font(.system(size: 8, weight: .heavy))
                .tracking(0.8)
                .foregroundColor(isSelected ? .appText : .appMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isSelected ? Color.appText.opacity(0.12) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isSelected ? Color.appText.opacity(0.28) : Color.appBorder, lineWidth: 1)
        )
        .overlay(alignment: .bottom) {
            if isSelected {
                Capsule()
                    .fill(Color.appText)
                    .frame(width: 16, height: 2)
                    .offset(y: 1)
            }
        }
    }
}

enum ForgeFormat {
    /// 5000 -> "5 000", 2400 -> "2 400"
    static func thousands(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "\u{202F}"
        formatter.usesGroupingSeparator = true
        formatter.locale = Locale(identifier: "en_US")
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value.rounded())) ?? "\(Int(value))"
    }

    /// 10000 -> "10k"
    static func short(_ value: Double) -> String {
        value >= 1000 ? "\(Int((value / 1000).rounded()))k" : "\(Int(value))"
    }
}
