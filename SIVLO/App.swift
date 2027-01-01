import SwiftUI

@main
struct SIVLOApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(.primary)
                .preferredColorScheme(.light)
        }
    }
}
