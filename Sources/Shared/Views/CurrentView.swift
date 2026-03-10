#if os(iOS)
import UIKit
#elseif os(watchOS)
import WatchKit
#endif
import SwiftUI

public struct CurrentView: View {
    @EnvironmentObject private var manager: TimeBlockManager

    @State private var now = Date()
    @State private var hapticTimer: Timer? = nil
    @State private var showBlockEndModal = false
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    public init() {}

    private var block: Activity? { manager.blockState.currentBlock }
    private var isFocusing: Bool { manager.blockState.isFocusing }
    private var remaining: TimeInterval {
        guard let block else { return 0 }
        return max(block.endTime.timeIntervalSince(now), 0)
    }

    private var focusElapsed: TimeInterval {
        guard let blockID = block?.id else { return 0 }
        let sessions = manager.focusEngine.sessions.filter { $0.blockID == blockID }
        let closed = sessions.filter { !$0.isOpen }.reduce(0) { $0 + $1.elapsed }
        if let open = manager.focusEngine.currentSession, open.blockID == blockID {
            return closed + max(now.timeIntervalSince(open.startDate), 0)
        }
        return closed
    }

    private var displayActivity: Activity? {
        block ?? manager.activeActivity
    }

    private var hasPriorSessions: Bool {
        guard let blockID = block?.id else { return false }
        return manager.focusEngine.sessions.contains { !$0.isOpen && $0.blockID == blockID }
    }

    private var buttonLabel: String {
        isFocusing ? "Focusing" : (hasPriorSessions ? "Resume" : "Start Focus")
    }

    private var blockProgress: Double {
        guard let b = block else { return 0 }
        return max(0, min(1, 1.0 - remaining / b.duration))
    }

    private var ringColor: Color {
        guard let b = block else { return Color.accentColor }
        return blockProgress > 0.9 ? DS.Color.ringAlert : DS.Color.category(b.category)
    }

    private func categoryIcon(_ c: Activity.Category) -> String {
        switch c {
        case .work:     return "laptopcomputer"
        case .personal: return "person"
        case .health:   return "figure.run"
        case .learning: return "book"
        case .social:   return "bubble.left.and.bubble.right"
        case .rest:     return "moon.zzz"
        case .other:    return "circle"
        }
    }

    public var body: some View {
        GeometryReader { geo in
            let ringSize = min(geo.size.width - 80, min(geo.size.height * 0.40, 280))

            VStack(spacing: 0) {
                // ── Header ──
                VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                    if let activity = displayActivity {
                        HStack(spacing: DS.Spacing.sm) {
                            categoryChip(activity.category)
                            Spacer()
                            Text(timeRangeString(for: activity))
                                .font(DS.Font.blockTime)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Text(activity.title)
                            .font(.title3.weight(.semibold))
                            .kerning(0.3)
                            .foregroundStyle(.white)
                    } else {
                        Text("No Scheduled Activity")
                            .font(DS.Font.sectionLabel)
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.top, DS.Spacing.lg)

                Spacer()

                // ── Ring ──
                ZStack {
                    ProgressRing(progress: blockProgress, color: ringColor, lineWidth: 18)
                    VStack(spacing: 6) {
                        if let b = block {
                            Image(systemName: categoryIcon(b.category))
                                .font(.system(size: 28))
                                .foregroundStyle(ringColor.opacity(0.7))
                        }
                        Text(remaining.clockString)
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .frame(width: ringSize, height: ringSize)

                Spacer(minLength: 20)

                // ── Elapsed Hero ──
                VStack(spacing: 6) {
                    Text(focusElapsed.clockString)
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .tracking(1.0)
                    Text("FOCUS TIME")
                        .font(.caption.weight(.medium))
                        .kerning(2.0)
                        .foregroundStyle(.white.opacity(0.4))
                }

                Spacer()

                // ── Buttons ──
                VStack(spacing: DS.Spacing.sm) {
                    Button {
                        manager.startFocus()
                    } label: {
                        Text(buttonLabel).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(isFocusing || block == nil)

                    Button("Pause") {
                        manager.pauseFocus()
                    }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                    .disabled(!isFocusing)
                }
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.bottom, DS.Spacing.lg)
            }
        }
        .preferredColorScheme(.dark)
        .background(Color.black.ignoresSafeArea())
        .onReceive(ticker) { time in now = time }
        .onChange(of: manager.blockState.phase) { _, newPhase in
            showBlockEndModal = (newPhase == .ended)
            if newPhase == .ended { startRepeatingHaptic() } else { stopRepeatingHaptic() }
        }
        .onDisappear { stopRepeatingHaptic() }
        .fullScreenCover(isPresented: $showBlockEndModal) {
            BlockEndModal(
                endedBlock: block,
                nextBlock: nextScheduledBlock,
                focusElapsed: focusElapsed,
                onDismiss: { stopRepeatingHaptic() },
                onAcknowledge: { manager.acknowledgeBlockEnd() },
                onStartNext: { next in
                    manager.acknowledgeBlockEnd()
                    manager.startActivity(next)
                }
            )
            .preferredColorScheme(.dark)
        }
    }

    // MARK: - Category Chip

    private func categoryChip(_ category: Activity.Category) -> some View {
        let color = DS.Color.category(category)
        return HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(category.rawValue.uppercased())
                .font(.caption.weight(.medium))
                .kerning(1.2)
                .foregroundStyle(color)
        }
        .padding(.horizontal, DS.Spacing.sm)
        .padding(.vertical, DS.Spacing.xs)
        .background(
            Capsule()
                .fill(color.opacity(0.12))
        )
    }

    // MARK: - Helpers

    private var nextScheduledBlock: Activity? {
        guard let block else { return nil }
        return BlockResolver.nextBlock(after: block, from: manager.activities)
    }

    private func timeRangeString(for activity: Activity) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: activity.startTime)) – \(formatter.string(from: activity.endTime))"
    }

    private func triggerHaptic() {
        #if os(iOS)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #endif
    }

    private func startRepeatingHaptic() {
        #if os(iOS)
        triggerHaptic()
        hapticTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { _ in
            self.triggerHaptic()
        }
        #endif
    }

    private func stopRepeatingHaptic() {
        hapticTimer?.invalidate()
        hapticTimer = nil
    }
}

// MARK: - Block End Modal

private struct BlockEndModal: View {
    let endedBlock: Activity?
    let nextBlock: Activity?
    let focusElapsed: TimeInterval
    let onDismiss: () -> Void
    let onAcknowledge: () -> Void
    let onStartNext: (Activity) -> Void

    @State private var iconScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.black.opacity(0.92)
                .ignoresSafeArea()

            VStack(spacing: DS.Spacing.lg) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 56))
                    .foregroundStyle(DS.Color.success)
                    .scaleEffect(iconScale)
                    .onAppear {
                        withAnimation(.easeOut(duration: 0.4)) {
                            iconScale = 1.15
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            withAnimation(.easeIn(duration: 0.2)) {
                                iconScale = 1.0
                            }
                        }
                    }

                Text("Block Complete")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)

                if let block = endedBlock {
                    Text("\(block.title) has ended.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 4) {
                    Text(focusElapsed.clockString)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("focus time logged")
                        .font(.caption.weight(.medium))
                        .kerning(1.5)
                        .foregroundStyle(.white.opacity(0.4))
                }

                VStack(spacing: DS.Spacing.sm) {
                    Button {
                        onDismiss()
                        onAcknowledge()
                    } label: {
                        Text("Acknowledge")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    if let next = nextBlock {
                        Button {
                            onDismiss()
                            onStartNext(next)
                        } label: {
                            Text("Start: \(next.title) →")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                }
                .padding(.top, DS.Spacing.xs)
            }
            .padding(DS.Spacing.xl)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .fill(Color.white.opacity(0.07))
            )
            .cardShadow()
            .padding(DS.Spacing.lg)
        }
    }
}
