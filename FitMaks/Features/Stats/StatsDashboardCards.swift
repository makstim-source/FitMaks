import SwiftUI

struct StatsHeroScoreCard: View {
    let currentPerfectStreak: Int
    let bestPerfectStreak30: Int
    let perfectDays30: Int
    var onShare: (() -> Void)? = nil

    private var cappedStreak: Double {
        min(Double(currentPerfectStreak), AppRules.weeklyStreakTarget)
    }

    private var weeklyProgress: Double {
        cappedStreak / AppRules.weeklyStreakTarget
    }

    private var scoreMessage: String {
        switch currentPerfectStreak {
        case 7...:
            return "You are on a serious run."
        case 3..<7:
            return "Momentum is real now."
        case 1..<3:
            return "Protect the streak."
        default:
            return "One perfect day starts it."
        }
    }

    var body: some View {
        let light = isLightAppTheme()

        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Label("STREAK MODE", systemImage: "flame.fill")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.dataKcal)
                        .tracking(0.8)

                    Text(scoreMessage)
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundColor(.appText)
                        .lineLimit(2)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 0) {
                    ZStack {
                        // a perfect day is a calorie goal met, so the streak burns in the calories colour; kept soft
                        // enough that the number in front of it stays readable
                        Image(systemName: "flame.fill")
                            .font(.system(size: 64, weight: .black))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        Color.dataKcal.opacity(0.62),
                                        Color.dataKcal.opacity(0.34),
                                        Color.dataKcal.opacity(0.10)
                                    ],
                                    startPoint: .bottom,
                                    endPoint: .top
                                )
                            )
                            .scaleEffect(0.98)

                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text("\(currentPerfectStreak)")
                                .font(.system(size: 52, weight: .black))
                            Text("d")
                                .font(.system(size: 20, weight: .black))
                        }
                        .foregroundColor(.appText)
                        .shadow(color: Color.appBackgroundEnd.opacity(0.55), radius: 3, x: 0, y: 1)
                    }
                    .frame(width: 104, height: 70, alignment: .trailing)

                    Text("current streak")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.appMuted)
                }
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.appText.opacity(0.08))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.dataKcal.opacity(0.55), Color.dataKcal],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: currentPerfectStreak > 0 ? max(CGFloat(12), proxy.size.width * CGFloat(weeklyProgress)) : 0)
                        .shadow(color: Color.dataKcal.opacity(0.7), radius: 8)
                }
            }
            .frame(height: 10)

            HStack {
                Text("\(Int(cappedStreak))/\(Int(AppRules.weeklyStreakTarget)) weekly flame")
                    .font(.caption2)
                    .fontWeight(.heavy)
                    .foregroundColor(.appMuted)

                Spacer()

                Text(AppRules.calorieGraceLabel)
                    .font(.caption2)
                    .fontWeight(.heavy)
                    .foregroundColor(.appMuted)
            }

            HStack(spacing: 10) {
                StatsScorePill(title: "Best 30d", value: "\(bestPerfectStreak30)d", icon: "flame.fill")
                StatsScorePill(title: "Perfect days", value: "\(perfectDays30)/30", icon: "sparkles")
            }
        }
        .padding(20)
        // a perfect day is the calories goal met: the card is washed and edged in the calories colour
        .background(ForgeMetricPlate(tint: .dataKcal, cornerRadius: 30))
        .shadow(color: light ? Color.black.opacity(0.06) : themeShadowColor(), radius: 24, x: 0, y: 12)
    }
}

struct StatsWeeklyArena: View {
    let stats: [DayProgress]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("7-Day Streak Board")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.appText)

                Spacer()

                // the legend of the chips below: each letter in its metric's colour
                HStack(spacing: 0) {
                    Text("C").foregroundColor(.dataKcal)
                    Text(" / ").foregroundColor(.appMuted)
                    Text("P").foregroundColor(.dataProtein)
                    Text(" / ").foregroundColor(.appMuted)
                    Text("S").foregroundColor(.dataSteps)
                }
                .font(.caption2)
                .fontWeight(.bold)
            }

            ForEach(stats, id: \.date) { stat in
                StatsDayBadgeRow(stat: stat)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color.appElevated))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.appBorder, lineWidth: 1))
    }
}

struct StatsFuelChart: View {
    let stats: [DayProgress]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Calorie Balance")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(.appText)

                Spacer()

                Text(AppRules.calorieGraceLabel)
                    .font(.caption2)
                    .fontWeight(.heavy)
                    .foregroundColor(.appMuted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.appText.opacity(0.08)))
            }

            Text("One clean read per day: under target fills the bar, up to 3% over stays in grace, bigger overages turn red.")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.appMuted)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 11) {
                ForEach(stats, id: \.date) { stat in
                    StatsCalorieBalanceRow(stat: stat)
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color.appElevated))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.appBorder, lineWidth: 1))
    }
}

struct StatsDayBadgeRow: View {
    let stat: DayProgress

    var body: some View {
        let light = isLightAppTheme()

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text(StatsFormatters.dayName(stat.date))
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.appMuted)

                    Text(StatsFormatters.dayNumber(stat.date))
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(.appText)
                }
                .frame(width: 42)

                Text(stat.mode.emoji)
                    .font(.title3)
                    .frame(width: 30)

                HStack(spacing: 6) {
                    StatsBadgeChip(text: "C", isOn: stat.calorieWin, color: .dataKcal)
                    StatsBadgeChip(text: "P", isOn: stat.proteinWin, color: .dataProtein)
                    StatsBadgeChip(text: "S", isOn: stat.stepWin, color: .dataSteps)
                }

                Spacer(minLength: 6)

                if stat.isPerfect {
                    // a success mark, not a metric: neutral
                    Image(systemName: "sparkles")
                        .foregroundColor(.appText)
                        .font(.headline)
                        .frame(width: 24)
                }
            }

            HStack(spacing: 7) {
                StatsDayMetricPill(
                    title: stat.hasFood && stat.consumed > stat.calorieGraceLimit ? "kcal over" : "kcal deficit",
                    value: stat.hasFood ? "\(abs(Int(stat.target - stat.consumed)))" : "—",
                    isOn: stat.calorieWin,
                    color: stat.hasFood && stat.consumed > stat.calorieGraceLimit ? .dataOver : .dataKcal,
                    forceHighlight: stat.hasFood && stat.consumed > stat.calorieGraceLimit
                )
                StatsDayMetricPill(
                    title: "protein",
                    value: "\(Int(stat.protein))/\(Int(stat.proteinTarget))g",
                    isOn: stat.proteinWin,
                    color: .dataProtein
                )
                StatsDayMetricPill(
                    title: "steps",
                    value: "\(StatsFormatters.compactWholeSteps(stat.effectiveSteps))/10k",
                    isOn: stat.stepWin,
                    color: .dataSteps,
                    disablesValueAnimation: true
                )
            }
            .transaction { transaction in
                transaction.animation = nil
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.appSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    stat.isPerfect
                        ? Color.appText.opacity(light ? 0.22 : 0.26)
                        : (light ? Color.appBorder.opacity(0.65) : Color.appSurface),
                    lineWidth: 1
                )
        )
    }
}

struct StatsDayMetricPill: View {
    let title: String
    let value: String
    let isOn: Bool
    let color: Color
    var disablesValueAnimation = false
    var forceHighlight = false

    private var highlighted: Bool { isOn || forceHighlight }

    var body: some View {
        let light = isLightAppTheme()

        // one metric per cell: washed and edged in its colour (full when the goal was hit or the day went over,
        // fainter otherwise), the label in that colour; the number stays text
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 7, weight: .heavy))
                .foregroundColor(highlighted ? color : color.opacity(0.7))
                .tracking(0.5)

            Text(value)
                .font(.system(size: disablesValueAnimation ? 10 : 11, weight: .heavy))
                .foregroundColor(.appText.opacity(highlighted ? 0.92 : (light ? 0.62 : 0.58)))
                .fontDesign(.rounded)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .contentTransition(.identity)
                .transaction { transaction in
                    transaction.animation = nil
                }
                .animation(nil, value: value)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ForgeMetricPlate(tint: highlighted ? color : color.opacity(0.55), cornerRadius: 12))
    }
}

struct StatsCalorieBalanceRow: View {
    let stat: DayProgress

    private var hasFood: Bool {
        stat.hasFood
    }

    private var isGrace: Bool {
        hasFood && stat.consumed > stat.target && stat.consumed <= stat.calorieGraceLimit
    }

    private var isOver: Bool {
        hasFood && stat.consumed > stat.calorieGraceLimit
    }

    private var calorieLabel: String {
        guard hasFood else { return "— kcal" }
        let diff = Int(stat.target - stat.consumed)
        if diff > 0 {
            return "-\(diff) kcal"
        } else if diff == 0 {
            return "0 kcal"
        } else {
            return "+\(abs(diff)) kcal"
        }
    }

    /// The bar is calorie data: the calories colour, red only past the grace window (grace is still a win).
    private var barColor: Color {
        !hasFood ? .appMuted : (isOver ? .dataOver : .dataKcal)
    }

    /// The day's kcal figure: the calories colour, red when over; "— kcal" (nothing logged) stays plain text.
    private var figureColor: Color {
        hasFood ? barColor : .appText
    }

    /// "N left" and "within 3% grace" are not bad news, so they read as muted text; only "N over" is red.
    private var statusColor: Color {
        isOver ? .dataOver : .appMuted
    }

    private var statusText: String {
        if !hasFood {
            return "no food logged"
        } else if isOver {
            return "\(Int(stat.consumed - stat.target)) over"
        } else if isGrace {
            return "within 3% grace"
        } else {
            return "\(Int(stat.target - stat.consumed)) left"
        }
    }

    private var fillRatio: Double {
        min(max(stat.consumed / max(stat.target, 1), 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text(StatsFormatters.dayName(stat.date))
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .frame(width: 34, alignment: .leading)

                Text(calorieLabel)
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundColor(figureColor)

                Spacer()

                Text(statusText)
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(statusColor)
                    .lineLimit(1)
            }

            GeometryReader { proxy in
                let forge = AppTheme.current.isForge
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(forge ? Color.appText.opacity(0.08) : Color.appBorder)

                    if forge && hasFood && !isOver && !isGrace {
                        // a day under target is a bar of metal heated as far as the day was eaten
                        Capsule()
                            .fill(LinearGradient(colors: ForgeHeat.heat, startPoint: .leading, endPoint: .trailing))
                            .frame(width: width)
                            .mask(alignment: .leading) {
                                Capsule().frame(width: max(CGFloat(4), width * CGFloat(fillRatio)))
                            }
                            .shadow(color: Color.dataKcal.opacity(0.7), radius: 6)
                    } else {
                        Capsule()
                            .fill(barColor.opacity(hasFood ? 0.95 : 0.22))
                            .frame(width: hasFood ? max(CGFloat(forge ? 4 : 8), width * CGFloat(fillRatio)) : (forge ? 4 : 8))
                            .shadow(color: hasFood ? barColor.opacity(0.7) : .clear, radius: 6)
                    }
                }
            }
            .frame(height: AppTheme.current.isForge ? 4 : 8)
        }
        .padding(11)
        // a logged day is one kcal reading: washed in the calories colour, red when over; an empty day stays neutral
        .background {
            if hasFood {
                ForgeMetricPlate(tint: barColor, cornerRadius: 17)
            } else {
                RoundedRectangle(cornerRadius: 17)
                    .fill(Color.appSurface)
                    .overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.appBorder, lineWidth: 1))
            }
        }
    }
}
