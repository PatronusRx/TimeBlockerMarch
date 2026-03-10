import SwiftUI

public struct WatchTimeBlockRootView: View {
    @ObservedObject private var manager: WatchTimeBlockManager

    public init(manager: WatchTimeBlockManager) {
        self.manager = manager
    }

    public var body: some View {
        WatchCurrentView()
            .environmentObject(manager)
            .environmentObject(manager as TimeBlockManager)
    }
}
