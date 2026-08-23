import SwiftUI

@main
struct AutoClickerApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        Window("AutoClicker", id: "main") {
            ContentView(model: model)
        }
        .defaultSize(width: 560, height: 700)
        .windowResizability(.contentMinSize)
        .commands {
            CommandMenu("Clicking") {
                Button(model.isRunning ? "Stop Clicking" : "Start Clicking") {
                    model.toggleClicking()
                }
                .disabled(!model.isRunning && !model.canStart)
            }

            HelpCommands()
        }

        Window("AutoClicker Help", id: "help") {
            HelpView()
        }
        .defaultSize(width: 540, height: 640)
        .windowResizability(.contentMinSize)

        MenuBarExtra {
            MenuBarContentView(model: model)
                .task {
                    model.activate()
                }
        } label: {
            Image(systemName: model.isRunning ? "cursorarrow.click.2" : "cursorarrow.click")
                .accessibilityLabel(model.isRunning ? "AutoClicker running" : "AutoClicker")
        }
        .menuBarExtraStyle(.menu)
    }
}
