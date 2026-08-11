import SwiftUI

@main
struct ResumeAIApp: App {
    @StateObject private var vm = ResumeViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(vm)
        }
    }
}
