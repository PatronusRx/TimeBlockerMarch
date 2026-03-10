import Charts
import SwiftUI

public struct ProfileView: View {
    @EnvironmentObject private var manager: TimeBlockManager

    private let analyticsService = AnalyticsService()

    public init() {}

    public var body: some View {
        let totals = analyticsService.totalTimeByCategory(activities: manager.activities)
        let chartData = Activity.Category.allCases.compactMap { category -> CategorySlice? in
            guard let value = totals[category], value > 0 else { return nil }
            return CategorySlice(category: category, duration: value)
        }
        let completionRate = analyticsService.completionRate(activities: manager.activities)
        let streak = analyticsService.currentStreak(activities: manager.activities)
        let totalDuration = chartData.reduce(0.0) { $0 + $1.duration }

        return ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.lg) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text("Analytics")
                        .font(.title2.weight(.bold))
                    Text(currentMonthYear)
                        .font(.subheadline)
                        .foregroundStyle(DS.Color.textSecondary)
                }
                .padding(.bottom, DS.Spacing.xs)

                // Donut Chart
                if !chartData.isEmpty {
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
                            Text("total")
                                .font(.caption)
                                .foregroundStyle(DS.Color.textSecondary)
                        }
                    }
                }

                // Category Breakdown
                VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                    Text("Category Breakdown")
                        .font(DS.Font.sectionLabel)
                        .padding(.bottom, DS.Spacing.xs)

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

private struct CategorySlice: Identifiable {
    let id = UUID()
    let category: Activity.Category
    let duration: TimeInterval
}
