import SwiftUI

struct HelpView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header

                HelpSection(title: "Getting Started", systemImage: "play.circle") {
                    Text("Choose a click target, mouse button, speed, and run limit in the main AutoClicker window. Select Start Clicking, or use your configured global shortcut, to start and stop from any app.")
                }

                HelpSection(title: "Click Targets", systemImage: "scope") {
                    Text("Current Pointer clicks wherever the pointer is when each click occurs. Fixed Position clicks a saved screen coordinate; select Choose Position and click the crosshair on any connected display.")
                }

                HelpSection(title: "Speed and Run Limit", systemImage: "gauge.with.dots.needle.67percent") {
                    Text("Set the speed in milliseconds or clicks per second. Choose Unlimited to continue until stopped, or Fixed Count to stop after the requested number of clicks.")
                    Text("Very high click rates are best effort. macOS and target apps may throttle, combine, or drop events.")
                }

                HelpSection(title: "Accessibility Permission", systemImage: "hand.raised") {
                    Text("AutoClicker needs Accessibility permission to post mouse events. Open System Settings → Privacy & Security → Accessibility, add the exact AutoClicker.app you are using, and enable it.")
                    Text("If permission stops working after the app is rebuilt or replaced, quit AutoClicker, remove old AutoClicker entries from Accessibility, add the current copy, enable it, and relaunch.")
                }

                HelpSection(title: "Opening the App for the First Time", systemImage: "lock.shield") {
                    Text("This free build is ad-hoc signed and not notarized. If macOS blocks it, right-click AutoClicker.app, choose Open, then confirm Open.")
                }

                HelpSection(title: "Responsible Use", systemImage: "exclamationmark.shield") {
                    Text("AutoClicker posts real mouse events. You are responsible for following the rules of every app, game, or service where you use automated clicking.")
                }

                Divider()

                HStack(spacing: 18) {
                    Link("Visit Inigo Romano's Website", destination: AppLinks.developerWebsite)
                    Link("Send Feedback or Suggestion", destination: AppLinks.feedbackBoard)
                }
                .font(.callout)
            }
            .padding(28)
        }
        .frame(minWidth: 480, idealWidth: 540, minHeight: 520, idealHeight: 640)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "cursorarrow.click.2")
                .font(.system(size: 34))
                .foregroundStyle(.tint)

            VStack(alignment: .leading, spacing: 3) {
                Text("AutoClicker Help")
                    .font(.title2.weight(.semibold))
                Text("Setup, usage, permissions, and troubleshooting")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct HelpSection<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                content
            }
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
