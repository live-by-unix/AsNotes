import SwiftUI
import SwiftData

@main
struct AsNotesApp: App {
    @StateObject private var dependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(dependencies)
                .tint(Color.AsNotes.accent)
        }
        .modelContainer(AsDataModel.makeContainer())
    }
}
