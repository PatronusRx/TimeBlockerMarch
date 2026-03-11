import Charts
import SwiftUI

public struct ProfileView: View {
    @EnvironmentObject private var manager: TimeBlockManager

    private let analyticsService = AnalyticsService()

    public init() {}

    public var body: some View {
        let totals = analyticsService.totalTimeByCategory(activities: manager.activities, focusSessions: manager.focusEngine.sessions)
        let chartData = Activity.Category.allCases.compactMap { category -> CategorySlice? in
            guard let value = totals[category], value > 0 else { return nil }
            return CategorySlice(category: category, duration: value)
        }
        let completionRate = analyticsService.completionRate(activities: manager.activities)
        let streak = analyticsService.currentStreak(activities: manager.activities)
        let totalDuration = chartData.reduce(0.0) { $0 + $1.duration }
        
        let focusedTimeToday = analyticsService.totalFocusedTimeToday(focusSessions: manager.focusEngine.sessions)
        let delta = analyticsService.plannedVsActualDelta(activities: manager.activities, focusSessions: manager.focusEngine.sessions)

        return ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.lg) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text("Analytics")
                        .font(.title2.weight(.bold))
                    Text("Today, \(DateFormatter.dayFormatter.string(from: Date()))")
                        .font(.subheadline)
                        .foregroundStyle(DS.Color.textSecondary)
                }
                .padding(.bottom, DS.Spacing.xs)

                // Total Focused Time Today
                VStack(spacing: DS.Spacing.sm) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Total Focused Time")
                                .font(.subheadline)
                                .foregroundStyle(DS.Color.textSecondary)
                            Text(focusedTimeToday.clockString)
                                .font(.title.weight(.bold))
                        }
                        Spacer()
                    }
                    .padding(DS.Spacing.md)
                    .background(DS.Color.surfaceSubtle)
                    .cornerRadius(DS.Spacing.sm)
                }

                // Planned vs Actual Delta
                VStack(spacing: DS.Spacing.sm) {
                    Text("Planned vs Actual")
                        .font(DS.Font.sectionLabel)
                    
                    if delta.planned > 0 || delta.actual > 0 {
                        HStack(spacing: DS.Spacing.lg) {
                            // Planned vs Actual Pie
                            if delta.planned > 0 || delta.actual > 0 {
                                Chart {
                                    if delta.planned > 0 {
                                        SectorMark(
                                            angle: .value("Planned", delta.planned),
                                            innerRadius: .ratio(0.6),
                                            angularInset: 2
                                        )
                                        .foregroundStyle(.blue.opacity(0.6))
                                        .opacity(0.7)
                                    }
                                    if delta.actual > 0 {
                                        SectorMark(
                                            angle: .value("Actual", delta.actual),
                                            innerRadius: .ratio(0.6),
                                            angularInset: 2
                                        )
                                        .foregroundStyle(.green)
                                    }
                                }
                                .frame(height: 140)
                            }
                            
                            // Stats
                            VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                                HStack(spacing: DS.Spacing.sm) {
                                    Circle()
                                        .fill(.blue.opacity(0.6))
                                        .frame(width: 8, height: 8)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Planned")
                                            .font(.caption)
                                            .foregroundStyle(DS.Color.textSecondary)
                                        Text(delta.planned.clockString)
                                            .font(.subheadline.weight(.semibold))
                                    }
                                }
                                
                                HStack(spacing: DS.Spacing.sm) {
                                    Circle()
                                        .fill(.green)
                                        .frame(width: 8, height: 8)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Actual")
                                            .font(.caption)
                                            .foregroundStyle(DS.Color.textSecondary)
                                        Text(delta.actual.clockString)
                                            .font(.subheadline.weight(.semibold))
                                    }
                                }
                                
                                Divider()
                                    .padding(.vertical, DS.Spacing.xs)
                                
                                HStack(spacing: DS.Spacing.sm) {
                                    Circle()
                                        .fill(delta.delta >= 0 ? .green : .orange)
                                        .frame(width: 8, height: 8)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Delta")
                                            .font(.caption)
                                            .foregroundStyle(DS.Color.textSecondary)
                                        HStack(spacing: 2) {
                                            Text(delta.delta >= 0 ? "+" : "")
                                            Text(delta.delta.clockString)
                                        }
                                        .font(.subheadline.weight(.semibold))
                                    }
                                }
                            }
                        }
                    } else {
                        Text("No activities scheduled for today")
                            .font(.caption)
                            .foregroundStyle(DS.Color.textSecondary)
                            .padding(DS.Spacing.md)
                    }
                }

                // Category Breakdown Donut Chart
                if !chartData.isEmpty {
                    VStack(spacing: DS.Spacing.sm) {
                        Text("Time by Category")
                            .font(DS.Font.sectionLabel)
                        
                        Chart(chartData) { item in
                            SectorMark(
                                angle: .value("Duration", item.duration),
                                innerRadius: .ratio(0.62),
                                angularInset: 3
                            )
                            .foregroundStyle(DS.Color.category(item.category))
                        }
                        .frame(height: 220)
                        .chartBackground { _ in
                            VStack(spacing: 2) {
                                Text(totalDuration.clockString)
                                    .font(.title2.weight(.bold))
                                Text("focused time")
                                    .font(.caption)
                                    .foregroundStyle(DS.Color.textSecondary)
                            }
                        }

                        // Category Breakdown List
                        VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                            ForEach(chartData) { item in
                                HStack(spacing: DS.Spacing.md) {
                                    Circle()
                                        .fill(DS.Color.category(item.category))
                                        .frame(width: 8, height: 8)
                                    Text(item.category.rawValue.capitalized)
                                        .font(.subheadline)
                                    Spacer()
                                    Text(item.duration.clockString)
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(DS.Color.textSecondary)
                                }
                                .padding(.vertical, DS.Spacing.xs)
                            }
                        }
                    }
                }

                // Stats
                VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                    Text("Stats")
                        .font(DS.Font.sectionLabel)
                        .padding(.bottom, DS.Spacing.xs)

                    HStack {
                        Text("Completion Rate")
                            .font(.subheadline)
                        Spacer()
                        Text(completionRate.formatted(.percent.precision(.fractionLength(0))))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(DS.Color.textSecondary)
                    }
                    .padding(.vertical, DS.Spacing.xs)

                    HStack {
                        Text("Current Streak")
                            .font(.subheadline)
                        Spacer()
                        Text("\(streak) day\(streak == 1 ? "" : "s")")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(DS.Color.textSecondary)
                    }
                    .padding(.vertical, DS.Spacing.xs)
                }
            }
            .padding(DS.Spacing.md)
        }
    }

    private var currentMonthYear: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: Date())
    }
}

extension DateFormatter {
    static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter
    }()
}

private struct CategorySlice: Identifiable {
    let id = UUID()
    let category: Activity.Category
    let duration: TimeInterval
}
