import SwiftUI

public struct TimeBlockRootView: View {
    @ObservedObject private var manager: TimeBlockManager

    public init(manager: TimeBlockManager) {
        self.manager = manager
    }

    public var body: some View {
        TabView {
            ScheduleView()
                .tabItem { Label("Schedule", systemImage: "calendar") }

            CurrentView()
                .tabItem { Label("Current", systemImage: "timer") }

            ProfileView()
                .tabItem { Label("Analytics", systemImage: "chart.bar") }
        }
        .toolbarBackground(.visible, for: .tabBar)
        .environmentObject(manager)
    }
}
