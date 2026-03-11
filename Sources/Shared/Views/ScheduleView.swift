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
                    Label("Add", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color.accentColor)
                        )
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)

            HStack(spacing: 0) {
                ForEach(weekDates(for: manager.selectedDate), id: \.self) { date in
                    let isSelected = calendar.isDate(date, inSameDayAs: manager.selectedDate)
                    let isToday    = calendar.isDateInToday(date)
                    Button {
                        manager.selectedDate = date
                    } label: {
                        VStack(spacing: 3) {
                            Text(weekdayAbbreviation(date))
                                .font(.system(.caption2, design: .rounded, weight: .medium))
                                .kerning(0.5)
                                .foregroundStyle(isSelected ? .white.opacity(0.85) : DS.Color.textSecondary)
                            Text(dayNumberString(date))
                                .font(.system(.callout, design: .rounded, weight: isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? .white : (isToday ? Color.accentColor : DS.Color.textPrimary))
                            Circle()
                                .fill(isToday && !isSelected ? Color.accentColor : Color.clear)
                                .frame(width: 4, height: 4)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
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
                .opacity(0.4)
        }
        .padding(.top, DS.Spacing.xs)
        .background(DS.Color.blockBackground)
    }

    // MARK: - Day Timeline

    private let hourHeight: CGFloat = 64

    private func dayTimeline(width: CGFloat, availableHeight: CGFloat) -> some View {
        return ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    hourGrid()

                    let totalBlockWidth = max(width - hourLabelWidth - 20, 0)
                    let activities = manager.activitiesForSelectedDate

                    if activities.isEmpty {
                        emptyDayView
                            .offset(x: hourLabelWidth + 20, y: hourHeight * 8)
                    } else {
                        let layout = computeOverlapLayout(activities)
                        ForEach(activities) { activity in
                            let info = layout[activity.id] ?? LayoutInfo(column: 0, totalColumns: 1)
                            taskBlock(
                                activity,
                                totalWidth: totalBlockWidth,
                                column: info.column,
                                totalColumns: info.totalColumns
                            )
                        }
                    }

                    if calendar.isDateInToday(manager.selectedDate) {
                        currentTimeIndicator(width: width)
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

    // MARK: - Empty Day View

    private var emptyDayView: some View {
        VStack(spacing: DS.Spacing.sm) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 36))
                .foregroundStyle(DS.Color.textSecondary.opacity(0.35))
            Text("No events")
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .foregroundStyle(DS.Color.textSecondary.opacity(0.5))
            Text("Tap + to add one")
                .font(.caption)
                .foregroundStyle(DS.Color.textSecondary.opacity(0.35))
        }
        .frame(width: 160)
    }

    // MARK: - Hour Grid

    private func hourGrid() -> some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { hour in
                hourRow(hour: hour)
            }
        }
    }

    private func hourRow(hour: Int) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // Hour label — aligned to the hour line
            Text(hourLabel(hour))
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(calendar.isDateInToday(manager.selectedDate) && calendar.component(.hour, from: now) == hour
                    ? Color.accentColor
                    : DS.Color.textSecondary.opacity(0.6))
                .frame(width: hourLabelWidth, alignment: .trailing)
                .padding(.trailing, 10)
                .offset(y: -7)

            VStack(spacing: 0) {
                // Solid hour line
                Rectangle()
                    .fill(DS.Color.hourLine.opacity(1.4))
                    .frame(height: 0.5)
                Spacer()
            }
            // 15-min sub-ticks only (quieter)
            .overlay(alignment: .topLeading) {
                ForEach([1, 2, 3], id: \.self) { quarter in
                    Rectangle()
                        .fill(Color.primary.opacity(quarter == 2 ? 0.055 : 0.028))
                        .frame(maxWidth: .infinity, maxHeight: 0.5)
                        .padding(.leading, 6)
                        .offset(y: CGFloat(quarter) * hourHeight / 4)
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
        totalColumns: Int
    ) -> some View {
        let startFraction = hourFraction(from: activity.startTime)
        let endFraction   = hourFraction(from: activity.endTime)
        let yOffset       = CGFloat(startFraction) * hourHeight
        // Minimum height: 15 min = hourHeight / 4; never shorter than that
        let naturalHeight = CGFloat(endFraction - startFraction) * hourHeight
        let blockHeight   = max(naturalHeight, hourHeight / 4)
        let catColor      = DS.Color.category(activity.category)
        let isActive      = manager.blockState.currentBlock?.id == activity.id
        let isCompleted   = activity.isCompleted

        let gap: CGFloat  = 4
        let columnWidth   = (totalWidth - gap * CGFloat(totalColumns - 1)) / CGFloat(totalColumns)
        let xOffset       = hourLabelWidth + 12 + CGFloat(column) * (columnWidth + gap)

        // Adaptive layout depending on how tall the block actually is
        let isShort       = blockHeight < hourHeight * 0.55  // < ~35pt — single line only
        let radius: CGFloat = min(blockHeight / 2, 10)

        return Group {
            ZStack(alignment: .topLeading) {
                // Background fill
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        isActive
                            ? catColor.opacity(0.22)
                            : catColor.opacity(0.11)
                    )

                // Subtle inner border
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        catColor.opacity(isActive ? 0.45 : 0.18),
                        lineWidth: isActive ? 1.5 : 0.75
                    )

                HStack(spacing: 0) {
                    // Left accent pill
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(catColor.opacity(isCompleted ? 0.4 : 1))
                        .frame(width: 4)
                        .padding(.vertical, 3)
                        .padding(.leading, 3)

                    if isShort {
                        // Short event: one compact line
                        Text(activity.title)
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .foregroundStyle(catColor)
                            .lineLimit(1)
                            .padding(.leading, 6)
                            .padding(.trailing, 6)
                    } else {
                        // Normal event: title on top, time below
                        VStack(alignment: .leading, spacing: 1) {
                            Text(activity.title)
                                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                                .foregroundStyle(isCompleted ? DS.Color.textSecondary : catColor)
                                .lineLimit(blockHeight > hourHeight * 1.1 ? 2 : 1)
                                .strikethrough(isCompleted, color: DS.Color.textSecondary)

                            Text(timeRangeString(for: activity))
                                .font(.system(.caption2, design: .rounded))
                                .foregroundStyle(DS.Color.textSecondary.opacity(0.8))
                                .lineLimit(1)
                        }
                        .padding(.leading, 7)
                        .padding(.trailing, 6)
                        .padding(.vertical, 5)
                    }

                    Spacer(minLength: 0)

                    // Active pulse dot
                    if isActive {
                        Circle()
                            .fill(catColor)
                            .frame(width: 6, height: 6)
                            .padding(.trailing, 7)
                            .padding(.top, 7)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .frame(width: columnWidth, height: blockHeight)
        .shadow(
            color: isActive ? catColor.opacity(0.22) : .black.opacity(0.04),
            radius: isActive ? 10 : 3,
            x: 0,
            y: isActive ? 4 : 1
        )
        .scaleEffect(isActive ? 1.012 : 1.0, anchor: .center)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: isActive)
        .offset(x: xOffset, y: yOffset)
    }

    // MARK: - Current Time Indicator

    private func currentTimeIndicator(width: CGFloat) -> some View {
        let fraction = hourFraction(from: now)
        let yOffset  = CGFloat(fraction) * hourHeight

        return HStack(spacing: 0) {
            // Leading dot aligned with the hour label edge
            Circle()
                .fill(Color.red)
                .frame(width: 9, height: 9)
                .shadow(color: .red.opacity(0.4), radius: 4, x: 0, y: 0)

            // Full-width line across the event area
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.red, Color.red.opacity(0.2)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1.5)
        }
        .frame(maxWidth: .infinity)
        .offset(x: hourLabelWidth - 2, y: yOffset - 4.5)
        .allowsHitTesting(false)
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
        if hour == 0  { return "12 AM" }
        if hour < 12  { return "\(hour) AM" }
        if hour == 12 { return "12 PM" }
        return "\(hour - 12) PM"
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
