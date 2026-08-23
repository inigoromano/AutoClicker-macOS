import AppKit
import SwiftUI

struct HelpCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("AutoClicker Help") {
                openWindow(id: "help")
                NSApplication.shared.activate(ignoringOtherApps: true)
            }
            .keyboardShortcut("?", modifiers: .command)

            Divider()

            Button("Send Feedback or Suggestion") {
                NSWorkspace.shared.open(AppLinks.feedbackBoard)
            }

            Button("Visit Inigo Romano's Website") {
                NSWorkspace.shared.open(AppLinks.developerWebsite)
            }
        }
    }
}
