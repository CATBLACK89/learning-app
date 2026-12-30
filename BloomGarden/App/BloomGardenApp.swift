import SwiftUI
import SwiftData

@main
@MainActor
struct BloomGardenApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var blocked = LocalDeviceIntegrity.isModifiedDevice

    var body: some Scene {
        WindowGroup {
            Group {
                if blocked {
                    ContentUnavailableView(
                        "Device security check",
                        systemImage: "lock.shield",
                        description: Text("BloomGarden can't open on a device where system modifications were detected. Your saved progress has not been changed.")
                    )
                } else {
                    GardenRoot()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active && LocalDeviceIntegrity.isModifiedDevice {
                    blocked = true
                }
            }
        }
    }
}

@MainActor
private struct GardenRoot: View {
    @StateObject private var store = PlayStore()

    var body: some View {
        if let container = store.modelContainer {
            content.modelContainer(container)
        } else {
            content
        }
    }

    private var content: some View {
        ContentView()
            .environmentObject(store)
            .environmentObject(store.voice)
            .preferredColorScheme(.light)
            .tint(.lagoon)
    }
}
