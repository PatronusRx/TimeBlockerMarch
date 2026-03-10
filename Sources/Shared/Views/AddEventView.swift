import SwiftUI

// MARK: - Add Event View

public struct AddEventView: View {
    @EnvironmentObject private var manager: TimeBlockManager
    @Binding var isPresented: Bool

    // Form state
    @State private var title = ""
    @State private var category: Activity.Category = .work
    @State private var startTime: Date = {
        let cal = Calendar.current
        let now = Date()
        let minute = cal.component(.minute, from: now)
        let roundedMinute = ((minute + 14) / 15) * 15
        return cal.date(bySetting: .minute, value: roundedMinute % 60, of: now)
            .flatMap { roundedMinute >= 60 ? cal.date(byAdding: .hour, value: 1, to: $0) : $0 }
            ?? now
    }()
    @State private var durationMinutes: Int = 60
    @State private var recurrence: Activity.Recurrence = .none
    @State private var showTimePicker = false
    @State private var customDuration = false

    @FocusState private var titleFocused: Bool

    private let calendar = Calendar.current
    private let durations = [15, 30, 45, 60, 90, 120]

    public init(isPresented: Binding<Bool>) {
        _isPresented = isPresented
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.Spacing.lg) {
                    titleSection
                    categorySection
                    timeSection
                    durationSection
                    recurrenceSection
                    saveButton
                }
                .padding(.horizontal, DS.Spacing.md)
                .padding(.top, DS.Spacing.md)
                .padding(.bottom, 40)
            }
            .background(DS.Color.blockBackground.ignoresSafeArea())
            .navigationTitle("New Event")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        isPresented = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(false)
    }

    // MARK: - Title Section

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            sectionHeader("What are you doing?")

            TextField("e.g. Deep work on project", text: $title)
                .font(.system(.title3, design: .rounded, weight: .medium))
                .padding(.horizontal, DS.Spacing.md)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.block, style: .continuous)
                        .fill(DS.Color.surfaceSubtle)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.block, style: .continuous)
                        .stroke(
                            titleFocused
                                ? DS.Color.category(category).opacity(0.5)
                                : DS.Color.borderSubtle,
                            lineWidth: titleFocused ? 1.5 : 0.5
                        )
                )
                .focused($titleFocused)
        }
    }

    // MARK: - Category Section

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            sectionHeader("Category")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.sm) {
                    ForEach(Activity.Category.allCases, id: \.self) { cat in
                        CategoryChip(
                            category: cat,
                            isSelected: category == cat
                        ) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                category = cat
                            }
                        }
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Time Section

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            sectionHeader("Start Time")

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    titleFocused = false
                    showTimePicker.toggle()
                }
            } label: {
                HStack {
                    Image(systemName: "clock.fill")
                        .font(.title3)
                        .foregroundStyle(DS.Color.category(category))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(formattedDate)
                            .font(.system(.caption, design: .rounded))
                            .foregroundStyle(DS.Color.textSecondary)
                        Text(formattedTime)
                            .font(.system(.title2, design: .rounded, weight: .semibold))
                            .foregroundStyle(DS.Color.textPrimary)
                    }

                    Spacer()

                    Image(systemName: showTimePicker ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DS.Color.textSecondary.opacity(0.6))
                }
                .padding(.horizontal, DS.Spacing.md)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.block, style: .continuous)
                        .fill(DS.Color.surfaceSubtle)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.block, style: .continuous)
                        .stroke(
                            showTimePicker
                                ? DS.Color.category(category).opacity(0.4)
                                : DS.Color.borderSubtle,
                            lineWidth: showTimePicker ? 1.5 : 0.5
                        )
                )
            }
            .buttonStyle(.plain)

            if showTimePicker {
                timePickerContent
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var timePickerContent: some View {
        VStack(spacing: DS.Spacing.sm) {
            // Quick time presets
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.sm) {
                    ForEach(quickTimeSlots, id: \.self) { date in
                        let isSelected = calendar.isDate(date, equalTo: startTime, toGranularity: .minute)
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                startTime = date
                            }
                        } label: {
                            Text(shortTime(date))
                                .font(.system(.subheadline, design: .rounded, weight: isSelected ? .bold : .medium))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .foregroundStyle(isSelected ? .white : DS.Color.textPrimary)
                                .background(
                                    RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                                        .fill(isSelected ? DS.Color.category(category) : DS.Color.surfaceSubtle)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                                        .stroke(isSelected ? Color.clear : DS.Color.borderSubtle, lineWidth: 0.5)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
            }

            // iOS Date Picker wheels for precise selection
            #if os(iOS)
            DatePicker(
                "Start time",
                selection: $startTime,
                displayedComponents: [.hourAndMinute]
            )
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxHeight: 150)
            .clipped()
            #else
            DatePicker(
                "Start time",
                selection: $startTime,
                displayedComponents: [.hourAndMinute]
            )
            .labelsHidden()
            #endif
        }
        .padding(DS.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .fill(DS.Color.surfaceSubtle)
        )
    }

    // MARK: - Duration Section

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                sectionHeader("Duration")
                Spacer()
                Text(formattedDuration)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(DS.Color.category(category))
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: DS.Spacing.sm), count: 3), spacing: DS.Spacing.sm) {
                ForEach(durations, id: \.self) { mins in
                    DurationChip(
                        minutes: mins,
                        isSelected: durationMinutes == mins && !customDuration,
                        accentColor: DS.Color.category(category)
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            durationMinutes = mins
                            customDuration = false
                        }
                    }
                }
            }

            // Custom duration stepper
            HStack(spacing: DS.Spacing.md) {
                Text("Custom")
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundStyle(DS.Color.textSecondary)

                Spacer()

                HStack(spacing: 0) {
                    stepperButton(systemName: "minus", enabled: durationMinutes > 15) {
                        adjustDuration(-15)
                    }

                    Text(formattedDuration)
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .frame(minWidth: 56)
                        .foregroundStyle(DS.Color.textPrimary)

                    stepperButton(systemName: "plus", enabled: durationMinutes < 480) {
                        adjustDuration(15)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                        .fill(DS.Color.surfaceSubtle)
                )
            }
            .padding(.top, DS.Spacing.xs)
        }
    }

    private func stepperButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(.body, weight: .semibold))
                .frame(width: 40, height: 40)
                .foregroundStyle(enabled ? DS.Color.category(category) : DS.Color.textSecondary.opacity(0.3))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: - Recurrence Section

    private var recurrenceSection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            sectionHeader("Repeat")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.sm) {
                    ForEach(Activity.Recurrence.allCases, id: \.self) { rec in
                        let isSelected = recurrence == rec
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                recurrence = rec
                            }
                        } label: {
                            HStack(spacing: 6) {
                                if rec != .none {
                                    Image(systemName: recurrenceIcon(rec))
                                        .font(.caption)
                                }
                                Text(recurrenceLabel(rec))
                                    .font(.system(.subheadline, design: .rounded, weight: isSelected ? .semibold : .medium))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .foregroundStyle(isSelected ? .white : DS.Color.textPrimary)
                            .background(
                                RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                                    .fill(isSelected ? DS.Color.category(category) : DS.Color.surfaceSubtle)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                                    .stroke(isSelected ? Color.clear : DS.Color.borderSubtle, lineWidth: 0.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        Button(action: saveEvent) {
            HStack(spacing: DS.Spacing.sm) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                Text("Add Event")
                    .font(.system(.headline, design: .rounded, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.block, style: .continuous)
                    .fill(
                        canSave
                            ? DS.Color.category(category)
                            : DS.Color.textSecondary.opacity(0.3)
                    )
            )
            .shadow(color: canSave ? DS.Color.category(category).opacity(0.3) : .clear, radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .disabled(!canSave)
        .animation(.easeInOut(duration: 0.2), value: canSave)
        .padding(.top, DS.Spacing.sm)
    }

    // MARK: - Section Header

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundStyle(DS.Color.textSecondary)
            .textCase(.uppercase)
            .kerning(0.5)
    }

    // MARK: - Logic

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func adjustDuration(_ delta: Int) {
        let newValue = durationMinutes + delta
        if newValue >= 15 && newValue <= 480 {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                customDuration = true
                durationMinutes = newValue
            }
        }
    }

    private func saveEvent() {
        let dayStart = calendar.startOfDay(for: manager.selectedDate)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        var comps = DateComponents()
        comps.hour = timeComponents.hour
        comps.minute = timeComponents.minute
        let finalStart = calendar.date(byAdding: comps, to: dayStart) ?? dayStart

        let activity = Activity(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            startTime: finalStart,
            duration: TimeInterval(durationMinutes * 60),
            recurrence: recurrence
        )
        manager.addActivity(activity)

        isPresented = false
    }

    // MARK: - Formatters

    private var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: startTime)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: manager.selectedDate)
    }

    private var formattedDuration: String {
        let h = durationMinutes / 60
        let m = durationMinutes % 60
        if h > 0 && m > 0 { return "\(h)h \(m)m" }
        return h > 0 ? "\(h)h" : "\(m)m"
    }

    private func shortTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    // Generate quick time presets: every 30 min from current hour
    private var quickTimeSlots: [Date] {
        let cal = Calendar.current
        let now = Date()
        let currentHour = cal.component(.hour, from: now)
        let start = cal.startOfDay(for: now)

        return (0..<10).compactMap { i -> Date? in
            let base = currentHour * 60  // current hour in minutes
            let rounded = ((base + 29) / 30) * 30  // round up to next 30m
            let slot = rounded + (i * 30)
            guard slot < 24 * 60 else { return nil }
            return cal.date(byAdding: .minute, value: slot, to: start)
        }
    }

    private func recurrenceLabel(_ rec: Activity.Recurrence) -> String {
        switch rec {
        case .none: return "Once"
        case .daily: return "Daily"
        case .weekdays: return "Weekdays"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        }
    }

    private func recurrenceIcon(_ rec: Activity.Recurrence) -> String {
        switch rec {
        case .none: return "1.circle"
        case .daily: return "arrow.clockwise"
        case .weekdays: return "briefcase"
        case .weekly: return "calendar"
        case .monthly: return "calendar.badge.clock"
        }
    }
}

// MARK: - Category Chip

private struct CategoryChip: View {
    let category: Activity.Category
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(DS.Color.category(category))
                    .frame(width: 10, height: 10)
                Text(category.rawValue.capitalized)
                    .font(.system(.subheadline, design: .rounded, weight: isSelected ? .bold : .medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .foregroundStyle(isSelected ? .white : DS.Color.textPrimary)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                    .fill(isSelected ? DS.Color.category(category) : DS.Color.surfaceSubtle)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                    .stroke(isSelected ? Color.clear : DS.Color.borderSubtle, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Duration Chip

private struct DurationChip: View {
    let minutes: Int
    let isSelected: Bool
    let accentColor: Color
    let action: () -> Void

    private var label: String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 && m > 0 { return "\(h)h \(m)m" }
        return h > 0 ? "\(h) hr" : "\(m) min"
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(.subheadline, design: .rounded, weight: isSelected ? .bold : .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(isSelected ? .white : DS.Color.textPrimary)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                        .fill(isSelected ? accentColor : DS.Color.surfaceSubtle)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.dayButton, style: .continuous)
                        .stroke(isSelected ? Color.clear : DS.Color.borderSubtle, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }
}
