import SwiftUI

struct StatsMetricGrid: View {
    let calorieWins: Int
    let proteinWins: Int
    let stepWins: Int
    let weeklyScore: Int
    let avgCalories: Double
    let totalSteps: Double

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
            StatsMetricCard(icon: "leaf.fill", title: "Calorie wins", value: "\(calorieWins)/7", subtitle: AppRules.calorieGraceLabel, color: .dataKcal)
            StatsMetricCard(icon: "drop.fill", title: "Protein closes", value: "\(proteinWins)/7", subtitle: AppRules.completionGraceLabel, color: .dataProtein)
            StatsMetricCard(icon: "shoeprints.fill", title: "10k days", value: "\(stepWins)/7", subtitle: "\(StatsFormatters.compactSteps(totalSteps)) total", color: .dataSteps)
            StatsMetricCard(icon: "chart.line.uptrend.xyaxis", title: "Window score", value: "\(weeklyScore)%", subtitle: "\(Int(avgCalories)) kcal avg", color: .appText)
        }
    }
}

struct StatsLast7DaysReportButton: View {
    /// the very report the tap opens, so the row and the report never disagree
    let report: WeeklyReportData
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last 7 days report")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(.appText)

                    Text(report.dateRangeLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.appMuted)

                    Text("\(report.weeklyScore)% score · \(report.perfectDays)/\(report.days.count) perfect days")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(report.isLowScore ? .dataOver : .appMuted)
                }

                Spacer(minLength: 10)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .black))
                    .foregroundColor(.appMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            // a navigation row: a plain surface; only the score line above may turn red for a weak week
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.appSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(Color.appBorder, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

struct StatsChallengeCard: View {
    let currentPerfectStreak: Int
    let remainingChecks: Int

    private var title: String {
        currentPerfectStreak == 0 ? "Start the next streak." : "Keep the chain alive."
    }

    private var text: String {
        if currentPerfectStreak == 0 {
            return "A missed day does not kill the week. Close calories, protein, and 10k once to light the chain again."
        }

        return "Today is not a test of the whole week. It is just the next link: calories, protein, 10k."
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.appText.opacity(0.08))
                Image(systemName: remainingChecks == 0 ? "crown.fill" : "scope")
                    .font(.title2)
                    .foregroundColor(.appText)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.heavy)
                    .foregroundColor(.appText)

                Text(text)
                    .font(.subheadline)
                    .foregroundColor(.appMuted)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.appElevated)
        )
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.appBorder, lineWidth: 1))
    }
}

struct StatsScorePill: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        let light = isLightAppTheme()

        HStack(spacing: 7) {
            // streak and perfect days are the calories goal met: the icon carries that colour
            Image(systemName: icon)
                .foregroundColor(.dataKcal)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundColor(.appMuted)
                Text(value)
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(.appText)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(Capsule().fill(light ? Color.appSurface.opacity(0.92) : Color.appText.opacity(0.07)))
        .overlay(
            Capsule()
                .stroke(light ? Color.appBorder.opacity(0.7) : Color.appBorder, lineWidth: 1)
        )
    }
}

struct StatsMetricCard: View {
    let icon: String
    let title: String
    let value: String
    let subtitle: String
    let color: Color

    /// one metric's card (calories, protein, steps) is washed in its colour; the score card (plain text colour) is not
    private var isMetric: Bool { color != Color.appText }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundColor(color)
                .frame(width: 32, height: 32)
                .background(Circle().fill(color.opacity(0.13)))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(isMetric ? color : .appMuted)

                Text(value)
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.appText)

                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.appMuted)
                    .lineLimit(1)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if isMetric {
                ForgeMetricPlate(tint: color, cornerRadius: 24)
            } else {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.appElevated)
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.appBorder, lineWidth: 1))
            }
        }
    }
}

struct StatsBadgeChip: View {
    let text: String
    let isOn: Bool
    let color: Color

    var body: some View {
        let light = isLightAppTheme()

        Text(text)
            .font(.system(size: 11, weight: .black))
            .foregroundColor(isOn ? .appAccentText : .appMuted)
            .frame(width: 26, height: 22)
            .background(Capsule().fill(isOn ? color : (light ? Color.appSurface : Color.appBorder)))
            .overlay(
                Capsule()
                    .stroke(light && !isOn ? Color.appBorder.opacity(0.7) : Color.clear, lineWidth: 1)
            )
    }
}

enum StatsFormatters {
    static func dayName(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).uppercased()
    }

    static func dayNumber(_ date: Date) -> String {
        "\(Calendar.current.component(.day, from: date))"
    }

    static func shortDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }

    static func compactSteps(_ value: Double) -> String {
        guard value >= 1000 else { return "\(Int(value.rounded()))" }

        let thousands = value / 1000
        if thousands >= 10 || thousands.rounded() == thousands {
            return "\(Int(thousands.rounded()))k"
        }

        return String(format: "%.1fk", thousands)
    }

    static func compactWholeSteps(_ value: Double) -> String {
        guard value >= 1000 else { return "\(Int(value.rounded()))" }
        return "\(Int((value / 1000).rounded()))k"
    }
}
