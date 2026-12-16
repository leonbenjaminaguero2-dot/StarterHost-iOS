import SwiftUI

@main
struct HostStarterApp: App {
    @StateObject private var model = HostModel()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(model).preferredColorScheme(.dark) }
    }
}
