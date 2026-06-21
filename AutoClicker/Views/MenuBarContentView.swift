import AppKit
import SwiftUI

struct MenuBarContentView: View {
    @ObservedObject var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(model.isRunning ? "Stop Clicking" : "Start Clicking") {
            model.toggleClicking()
        }
        .disabled(!model.isRunning && !model.canStart)

        if model.isRunning {
            Text("\(model.clicksCompleted.formatted()) clicks")
        } else {
            Text(model.statusMessage)
        }

        Divider()

        Button("Open AutoClicker") {
            openWindow(id: "main")
            NSApplication.shared.activate(ignoringOtherApps: true)
        }

        Button("Quit AutoClicker") {
            model.quit()
        }
        .keyboardShortcut("q")
    }
}
