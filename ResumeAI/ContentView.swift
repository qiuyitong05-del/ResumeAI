import SwiftUI

struct ContentView: View {
    @EnvironmentObject var vm: ResumeViewModel

    var body: some View {
        NavigationStack {
            if vm.hasResult {
                EditResumeView()
            } else {
                InputView()
            }
        }
    }
}
