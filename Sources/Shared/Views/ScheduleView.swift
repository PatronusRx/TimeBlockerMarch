import SwiftUI
import Combine

public struct ScheduleView: View {
    @EnvironmentObject private var manager: TimeBlockManager
    @State private var showCalendar = false
    @State private var showAddSheet = false
    @State private var now = Date()

    private let calendar = Calendar.current
    private let hourLabelWidth: CGFloat = 48

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            weekStripHeader
            if showCalendar {
                #if os(iOS)
                DatePicker(
                    "Select Date",
                    selection: $manager.selectedDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .padding(.horizontal)
                .transition(.opacity.combined(with: .move(edge: .top)))
                #else
                DatePicker(
                    "Select Date",
                    selection: $manager.selectedDate,
                    displayedComponents: .date
                )
                .padding(.horizontal)
                .transition(.opacity.combined(with: .move(edge: .top)))
                #endif
            }
            GeometryReader { geo in
                dayTimeline(width: geo.size.width, availableHeight: geo.size.height)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showCalendar)
        .sheet(isPresented: $showAddSheet) {
            AddEventView(isPresented: $showAddSheet)
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { date in
            now = date
        }
        .onChange(of: manager.selectedDate) { _, _ in
            withAnimation(.easeInOut(duration: 0.25)) {
                showCalendar = false
            }
        }
    }

    // MARK: - Week Strip Header

    private var weekStripHeader: some View {
        VStack(spacing: DS.Spacing.xs) {
            HStack {
                Button {
                    showCalendar.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Text(monthYearString)
                            .font(DS.Font.sectionLabel)
                            .kerning(0.2)
                            .foregroundStyle(DS.Color.textPrimary)
                        Image(systemName: showCalendar ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.Color.textSecondary.opacity(0.6))
                    }
                }
                .buttonStyle(.plain)
                Spacer()
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(DS.Color.textSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)

            HStack(spacing: 0) {
                ForEach(weekDates(for: manager.selectedDate), id: \.self) { date in
                    let isSelected = calendar.isDate(date, inSameDayAs: manager.selectedDate)
                    Button {
                        manager.selectedDate = date
                    } label: {
                        VStack(spacing: 4) {
                            Text(dayNumberString(date))
                                .font(.system(.body, design: .rounded).bold())
                                .foregroundStyle(isSelected ? .white : DS.Color.textPrimary)
                            Text(weekdayAbbreviation(date))
                                .font(DS.Font.weekdayAbbr)
                                .kerning(0.8)
                                .foregroundStyle(isSelected ? .white.opacity(0.8) : DS.Color.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DS.Spacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                                .fill(isSelected ? Color.accentColor : Color.clear)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, DS.Spacing.sm)

            Divider()
        }
        .padding(.top, DS.Spacing.xs)
    }

    // MARK: - Day Timeline

    private func dayTimeline(width: CGFloat, availableHeight: CGFloat) -> some View {
        let hourHeight = availableHeight / 12

        return ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: true) {
                ZStack(alignment: .topLeading) {
                    hourGrid(hourHeight: hourHeight)

                    let totalBlockWidth = max(width - hourLabelWidth - 16, 0)
                    let layout = computeOverlapLayout(manager.activitiesForSelectedDate)
                    ForEach(manager.activitiesForSelectedDate) { activity in
                        let info = layout[activity.id] ?? LayoutInfo(column: 0, totalColumns: 1)
                        taskBlock(
                            activity,
                            totalWidth: totalBlockWidth,
                            column: info.column,
                            totalColumns: info.totalColumns,
                            hourHeight: hourHeight
                        )
                    }

                    if calendar.isDateInToday(manager.selectedDate) {
                        currentTimeIndicator(width: width, hourHeight: hourHeight)
                    }
                }
                .frame(height: 24 * hourHeight)
            }
            .onAppear {
                let hour = calendar.component(.hour, from: now)
                let scrollTarget = max(hour - 1, 0)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    proxy.scrollTo("hour-\(scrollTarget)", anchor: .top)
                }
            }
            .onChange(of: manager.selectedDate) { _, _ in
                if calendar.isDateInToday(manager.selectedDate) {
                    let hour = calendar.component(.hour, from: now)
                    let scrollTarget = max(hour - 1, 0)
                    proxy.scrollTo("hour-\(scrollTarget)", anchor: .top)
                } else {
                    if let first = manager.activitiesForSelectedDate.first {
                        let h = calendar.component(.hour, from: first.startTime)
                        let scrollTarget = max(h - 1, 0)
                        proxy.scrollTo("hour-\(scrollTarget)", anchor: .top)
                    } else {
                        proxy.scrollTo("hour-8", anchor: .top)
                    }
                }
            }
        }
    }

    // MARK: - Hour Grid

    private func hourGrid(hourHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { hour in
                hourRow(hour: hour, hourHeight: hourHeight)
            }
        }
    }

    private func hourRow(hour: Int, hourHeight: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(hourLabel(hour))
                .font(DS.Font.hourLabel)
                .foregroundStyle(DS.Color.textSecondary)
                .frame(width: hourLabelWidth, alignment: .trailing)
                .padding(.trailing, DS.Spacing.sm)
                .offset(y: -6)

            VStack(spacing: 0) {
                Rectangle()
                    .fill(DS.Color.hourLine)
                    .frame(height: 0.5)
                Spacer()
            }
            .overlay(alignment: .topLeading) {
                ForEach(1..<12, id: \.self) { tick in
                    Rectangle()
                        .fill(Color.primary.opacity(tick % 3 == 0 ? 0.05 : 0.025))
                        .frame(maxWidth: .infinity, maxHeight: 0.5)
                        .offset(y: CGFloat(tick) * hourHeight / 12)
                }
            }
        }
        .frame(height: hourHeight)
        .id("hour-\(hour)")
    }

    // MARK: - Overlap Layout

    private struct LayoutInfo {
        let column: Int
        let totalColumns: Int
    }

    /// Assigns each activity a column index and total column count so overlapping
    /// events render side-by-side instead of stacking on top of each other.
    private func computeOverlapLayout(_ activities: [Activity]) -> [UUID: LayoutInfo] {
        guard !activities.isEmpty else { return [:] }

        // Sort by start time, then by longer duration first
        let sorted = activities.sorted {
            if $0.startTime == $1.startTime {
                return $0.duration > $1.duration
            }
            return $0.startTime < $1.startTime
        }

        // columns[i] = end time of the last activity placed in column i
        var columns: [Date] = []
        // Store column assignment per activity id
        var columnOf: [UUID: Int] = [:]
        // Track which activities form connected overlap groups
        // group index for each activity
        var groupOf: [UUID: Int] = [:]
        var groupMembers: [[UUID]] = []
        var currentGroupIndex = -1
        var currentGroupEnd: Date = .distantPast

        for activity in sorted {
            // Determine overlap group: if this activity starts before the
            // current group's latest end, it belongs to the same group.
            if activity.startTime < currentGroupEnd {
                // same group
            } else {
                // new group
                currentGroupIndex += 1
                groupMembers.append([])
                currentGroupEnd = activity.endTime
                // Reset columns for the new group
                columns.removeAll()
            }

            // Extend the group's end if this activity ends later
            if activity.endTime > currentGroupEnd {
                currentGroupEnd = activity.endTime
            }

            // Find the first column where this activity fits (doesn't overlap)
            var placed = false
            for col in 0..<columns.count {
                if activity.startTime >= columns[col] {
                    columns[col] = activity.endTime
                    columnOf[activity.id] = col
                    placed = true
                    break
                }
            }
            if !placed {
                columnOf[activity.id] = columns.count
                columns.append(activity.endTime)
            }

            groupOf[activity.id] = currentGroupIndex
            groupMembers[currentGroupIndex].append(activity.id)
        }

        // Compute total columns per group
        var groupColumnCounts: [Int: Int] = [:]
        for (groupIdx, members) in groupMembers.enumerated() {
            let maxCol = members.compactMap { columnOf[$0] }.max() ?? 0
            groupColumnCounts[groupIdx] = maxCol + 1
        }

        // Build final layout info
        var result: [UUID: LayoutInfo] = [:]
        for activity in activities {
            let col = columnOf[activity.id] ?? 0
            let group = groupOf[activity.id] ?? 0
            let total = groupColumnCounts[group] ?? 1
            result[activity.id] = LayoutInfo(column: col, totalColumns: total)
        }
        return result
    }

    // MARK: - Task Block

    private func taskBlock(
        _ activity: Activity,
        totalWidth: CGFloat,
        column: Int,
        totalColumns: Int,
        hourHeight: CGFloat
    ) -> some View {
        let startFraction = hourFraction(from: activity.startTime)
        let endFraction = hourFraction(from: activity.endTime)
        let yOffset = CGFloat(startFraction) * hourHeight
        let blockHeight = max(CGFloat(endFraction - startFraction) * hourHeight, hourHeight * 0.25)
        let catColor = DS.Color.category(activity.category)
        let isActive = manager.blockState.currentBlock?.id == activity.id

        let gap: CGFloat = 3
        let columnWidth = (totalWidth - gap * CGFloat(totalColumns - 1)) / CGFloat(totalColumns)
        let xOffset = hourLabelWidth + DS.Spacing.sm + CGFloat(column) * (columnWidth + gap)

        return HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(catColor)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(activity.title): \(timeRangeString(for: activity))")
                    .font(DS.Font.blockTitle)
                    .foregroundStyle(catColor)
                    .lineLimit(blockHeight > hourHeight * 0.5 ? 2 : 1)
            }
            .padding(.horizontal, totalColumns > 2 ? 6 : 10)
            .padding(.vertical, totalColumns > 2 ? 4 : 6)
        }
        .frame(width: columnWidth, height: blockHeight, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: totalColumns > 2 ? 10 : DS.Radius.block, style: .continuous)
                .fill(isActive ? catColor.opacity(0.20) : catColor.opacity(0.12))
        )
        .shadow(
            color: isActive ? catColor.opacity(0.18) : .black.opacity(0.05),
            radius: isActive ? 12 : 4,
            x: 0,
            y: isActive ? 4 : 2
        )
        .scaleEffect(isActive ? 1.01 : 1.0)
        .animation(.spring(response: 0.4), value: isActive)
        .offset(x: xOffset, y: yOffset)
    }

    // MARK: - Current Time Indicator

    private func currentTimeIndicator(width: CGFloat, hourHeight: CGFloat) -> some View {
        let fraction = hourFraction(from: now)
        let yOffset = CGFloat(fraction) * hourHeight

        return HStack(spacing: 0) {
            Circle()
                .fill(DS.Color.timeIndicator)
                .frame(width: 8, height: 8)
            Rectangle()
                .fill(DS.Color.timeIndicator)
                .frame(height: 1)
        }
        .offset(x: hourLabelWidth - 4, y: yOffset - 4)
    }

    // MARK: - Helpers

    private func hourFraction(from date: Date) -> Double {
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        return Double(comps.hour ?? 0) + Double(comps.minute ?? 0) / 60.0
    }

    private func weekDates(for date: Date) -> [Date] {
        var cal = calendar
        cal.firstWeekday = 2 // Monday
        guard let weekInterval = cal.dateInterval(of: .weekOfYear, for: date) else {
            return []
        }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: weekInterval.start) }
    }

    private func hourLabel(_ hour: Int) -> String {
        if hour == 0 { return "12A" }
        if hour < 12 { return "\(hour)A" }
        if hour == 12 { return "12P" }
        return "\(hour - 12)P"
    }

    private func dayNumberString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    private func weekdayAbbreviation(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).uppercased()
    }

    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: manager.selectedDate)
    }

    private func timeRangeString(for activity: Activity) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: activity.startTime)) – \(formatter.string(from: activity.endTime))"
    }
}
