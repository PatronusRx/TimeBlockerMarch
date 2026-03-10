#if os(watchOS)
import WatchKit
#endif
import SwiftUI

public struct WatchCurrentView: View {
    @EnvironmentObject private var manager: WatchTimeBlockManager

    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    public init() {}

    private var block: Activity? { manager.blockState.currentBlock }
    private var isFocusing: Bool { manager.blockState.isFocusing }
    private var needsAcknowledge: Bool { manager.blockState.phase == .ended }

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

    private var hasPriorSessions: Bool {
        guard let blockID = block?.id else { return false }
        return manager.focusEngine.sessions.contains { !$0.isOpen && $0.blockID == blockID }
    }

    private var displayActivity: Activity? { block ?? manager.activeActivity }

    private var blockProgress: Double {
        guard let b = block else { return 0 }
        return max(0, min(1, 1.0 - remaining / b.duration))
    }

    private var ringColor: Color {
        guard let b = block else { return Color.accentColor }
        return blockProgress > 0.9 ? DS.Color.ringAlert : DS.Color.category(b.category)
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: DS.Spacing.sm) {
                // Block title with category dot
                HStack(spacing: 4) {
                    if let cat = displayActivity?.category {
                        Circle()
                            .fill(DS.Color.category(cat))
                            .frame(width: 6, height: 6)
                    }
                    Text(displayActivity?.title ?? "No Active")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }

                // Remaining (ring)
                if block != nil {
                    ZStack {
                        ProgressRing(progress: blockProgress, color: ringColor, lineWidth: 6)
                        VStack(spacing: 2) {
                            Text(remaining.clockString)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text("left")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 110, height: 110)
                }

                // Elapsed (secondary)
                VStack(spacing: 2) {
                    Text(focusElapsed.clockString)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(DS.Color.textSecondary)
                    Text("elapsed")
                        .font(.caption2)
                        .foregroundStyle(DS.Color.textSecondary)
                }

                // Buttons stacked vertically
                VStack(spacing: DS.Spacing.xs) {
                    Button(isFocusing ? "Focusing" : (hasPriorSessions ? "Resume" : "Start")) {
                        manager.startFocus()
                    }
                    .disabled(isFocusing || block == nil)

                    Button("Pause") {
                        manager.pauseFocus()
                    }
                    .disabled(!isFocusing)
                }
            }
            .padding(.horizontal, DS.Spacing.sm)
        }
        .onReceive(ticker) { time in
            now = time
        }
        .onChange(of: manager.blockState.phase) { _, newPhase in
            if newPhase == .ended {
                triggerHaptic()
            }
        }
        .alert(
            "Block ended",
            isPresented: .constant(needsAcknowledge)
        ) {
            Button("Dismiss", role: .cancel) {
                manager.acknowledgeBlockEnd()
            }
        }
    }

    private func triggerHaptic() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.notification)
        #endif
    }
}
