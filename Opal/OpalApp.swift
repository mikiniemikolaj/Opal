import SwiftUI

@main
struct OpalApp: App {
    var body: some Scene {
        MenuBarExtra("Opal", systemImage: "rectangle.topthird.inset.filled") {
            Button("Zakończ Opal") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }
}
