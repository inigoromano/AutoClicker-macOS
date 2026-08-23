import SwiftUI

struct ContentView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {
                    statusHeader
                    targetSection
                    clickSection
                    speedSection
                    runLimitSection
                    shortcutSection
                    accessibilitySection

                    if let error = model.validationErrors.first {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 2)
                    }

                    Button {
                        model.toggleClicking()
                    } label: {
                        Label(
                            model.isRunning ? "Stop Clicking" : "Start Clicking",
                            systemImage: model.isRunning ? "stop.fill" : "play.fill"
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(model.isRunning ? .red : .accentColor)
                    .controlSize(.large)
                    .disabled(!model.isRunning && !model.canStart)

                    Text("Global toggle: \(model.configuration.hotKey.displayName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
            }

            Divider()
            footer
        }
        .frame(minWidth: 520, idealWidth: 560, minHeight: 620, idealHeight: 700)
        .background(Color(nsColor: .windowBackgroundColor))
        .task {
            model.activate()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSApplication.didBecomeActiveNotification
            )
        ) { _ in
            model.refreshAccessibilityStatus()
        }
    }

    private var footer: some View {
        HStack(spacing: 5) {
            Text("Made by")
            Link("Inigo Romano", destination: AppLinks.developerWebsite)

            Spacer()

            Link("Feedback & Suggestions", destination: AppLinks.feedbackBoard)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 24)
        .padding(.vertical, 11)
    }

    private var statusHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: model.isRunning ? "cursorarrow.click.2" : "cursorarrow.click")
                .font(.system(size: 30))
                .foregroundStyle(model.isRunning ? .green : .accentColor)
                .symbolEffect(.pulse, isActive: model.isRunning)

            VStack(alignment: .leading, spacing: 3) {
                Text(model.isRunning ? "AutoClicker is running" : "AutoClicker")
                    .font(.title2.weight(.semibold))
                Text(model.statusMessage)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if model.isRunning {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(model.clicksCompleted.formatted())
                        .font(.title3.monospacedDigit().weight(.semibold))
                    Text("clicks")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
    }

    private var targetSection: some View {
        SettingsGroup(title: "Click Target", systemImage: "scope") {
            Picker("Target", selection: $model.configuration.targetMode) {
                ForEach(ClickTargetMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if model.configuration.targetMode == .fixedPosition {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Screen coordinate")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(model.fixedPointDescription)
                            .monospacedDigit()
                    }
                    Spacer()
                    Button(model.isChoosingPosition ? "Choosing…" : "Choose Position") {
                        model.chooseFixedPosition()
                    }
                    .disabled(model.isChoosingPosition || model.isRunning)
                }
            } else {
                Text("Each click follows the pointer's current location.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var clickSection: some View {
        SettingsGroup(title: "Mouse Button", systemImage: "computermouse") {
            Picker("Button", selection: $model.configuration.button) {
                ForEach(ClickButton.allCases) { button in
                    Text(button.title).tag(button)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var speedSection: some View {
        SettingsGroup(title: "Speed", systemImage: "gauge.with.dots.needle.67percent") {
            Picker("Speed unit", selection: $model.speedUnit) {
                ForEach(SpeedUnit.allCases) { unit in
                    Text(unit.title).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            HStack {
                TextField(
                    model.speedUnit == .milliseconds ? "Milliseconds" : "Clicks per second",
                    value: Binding(
                        get: { model.speedInput },
                        set: { model.setSpeedInput($0) }
                    ),
                    format: .number.precision(.fractionLength(0...4))
                )
                .textFieldStyle(.roundedBorder)
                .monospacedDigit()

                Text(model.speedUnit == .milliseconds ? "ms" : "CPS")
                    .foregroundStyle(.secondary)
                    .frame(width: 34, alignment: .leading)
            }

            Text(
                model.speedUnit == .milliseconds
                    ? "Valid range: 1–60,000 ms."
                    : "Valid range: 0.0167–1,000 CPS. Very high rates are best effort."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var runLimitSection: some View {
        SettingsGroup(title: "Run Limit", systemImage: "number") {
            Picker(
                "Limit",
                selection: Binding(
                    get: { model.configuration.runLimit.isUnlimited },
                    set: { model.setRunUnlimited($0) }
                )
            ) {
                Text("Fixed Count").tag(false)
                Text("Unlimited").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if !model.configuration.runLimit.isUnlimited {
                HStack {
                    TextField(
                        "Click count",
                        value: Binding(
                            get: { model.configuration.runLimit.fixedCount },
                            set: { model.setFixedClickCount($0) }
                        ),
                        format: .number.grouping(.automatic)
                    )
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()

                    Text("clicks")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var shortcutSection: some View {
        SettingsGroup(title: "Global Shortcut", systemImage: "keyboard") {
            HStack {
                Picker("Key", selection: $model.configuration.hotKey.key) {
                    ForEach(HotKeyKey.allCases) { key in
                        Text(key.displayName).tag(key)
                    }
                }
                .labelsHidden()
                .frame(width: 100)

                Spacer()

                modifierToggle("⌃ Control", modifier: .control)
                modifierToggle("⌥ Option", modifier: .option)
                modifierToggle("⇧ Shift", modifier: .shift)
                modifierToggle("⌘ Command", modifier: .command)
            }

            if let hotKeyError = model.hotKeyError {
                Text(hotKeyError)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("Press \(model.configuration.hotKey.displayName) in any app to start or stop.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var accessibilitySection: some View {
        SettingsGroup(title: "Accessibility", systemImage: "hand.raised") {
            HStack {
                Label(
                    model.accessibilityTrusted ? "Access granted" : "Access required",
                    systemImage: model.accessibilityTrusted
                        ? "checkmark.circle.fill"
                        : "exclamationmark.circle.fill"
                )
                .foregroundStyle(model.accessibilityTrusted ? .green : .orange)

                Spacer()

                if !model.accessibilityTrusted {
                    HStack {
                        Button("Open Settings") {
                            model.openAccessibilitySettings()
                        }
                        Button("Request Access") {
                            model.requestAccessibilityPermission()
                        }
                    }
                } else {
                    Button("Check Again") {
                        model.refreshAccessibilityStatus()
                    }
                }
            }

            Text(
                model.accessibilityTrusted
                    ? "Permission is active for this copy of AutoClicker."
                    : "Enable this exact copy of AutoClicker. After rebuilding or replacing the app, remove the old entry and add it again."
            )
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func modifierToggle(
        _ title: String,
        modifier: HotKeyModifiers
    ) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { model.configuration.hotKey.modifiers.contains(modifier) },
                set: { model.setHotKeyModifier(modifier, enabled: $0) }
            )
        )
        .toggleStyle(.checkbox)
    }
}

private struct SettingsGroup<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    init(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
        } label: {
            Label(title, systemImage: systemImage)
                .font(.headline)
        }
    }
}
