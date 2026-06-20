import SwiftUI
import AppKit
import KeyboardShortcuts

struct SettingsView: View {
    @StateObject private var settings = Settings.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                saveSection
                behaviorSection
                timeLapseSection
                shortcutsSection
            }
            .padding(20)
        }
        .frame(width: 650)
        .onChange(of: settings.showDockIcon) { _ in
            NSApp.setActivationPolicy(settings.showDockIcon ? .regular : .accessory)
        }
    }

    // MARK: - Save Section

    private var saveSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Save")
                .font(.headline)

            LabeledContent("Filename pattern") {
                HStack(spacing: 8) {
                    TextField("", text: $settings.filenamePattern)
                        .textFieldStyle(.roundedBorder)

                    Button(action: showFilenameHelp) {
                        Image(systemName: "questionmark.circle")
                    }
                    .buttonStyle(.borderless)
                    .tooltip("Show filename pattern help")
                }
            }

            LabeledContent("") {
                let preview = FileSaver.generateFilename(
                    pattern: settings.filenamePattern,
                    counter: settings.captureCounter
                )
                Text("Preview: \(preview).\(settings.imageFormat.fileExtension)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            .labeledContentStyle(.customLabelHidden)

            LabeledContent("Image format") {
                HStack(spacing: 12) {
                    Picker("", selection: $settings.imageFormat) {
                        ForEach(ImageFormat.allCases) { format in
                            Text(format.rawValue.uppercased()).tag(format)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 140, alignment: .trailing)
                    .tooltip("Select the image format for saved screenshots")

                    if settings.imageFormat == .jpeg {
                        HStack(spacing: 6) {
                            Text("JPEG quality")

                            Picker("", selection: $settings.jpegQuality) {
                                ForEach(JPEGQuality.allCases) { quality in
                                    Text(quality.title).tag(quality)
                                }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .frame(width: 150)
                            .tooltip("Choose JPEG compression quality")
                        }
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                    }
                }
            }

            LabeledContent("Save folder") {
                HStack(spacing: 8) {
                    Text(settings.saveFolder)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundColor(.secondary)

                    Spacer(minLength: 8)

                    Button("Choose…") {
                        chooseSaveFolder()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tooltip("Choose the folder where screenshots are saved")
                }
            }
        }
    }

    // MARK: - Behavior Section

    private var behaviorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Behavior")
                .font(.headline)

            LabeledContent("Copy capture to clipboard") {
                Toggle("", isOn: $settings.copyToClipboard)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tooltip("Copy each captured image to the clipboard")
            }

            LabeledContent("Play capture sound") {
                Toggle("", isOn: $settings.playSound)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tooltip("Play a sound after each capture")
            }

            LabeledContent("Show dock icon") {
                Toggle("", isOn: $settings.showDockIcon)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tooltip("Show GreenClipper in the Dock")
            }
        }
        .labeledContentStyle(.rightAligned)
    }

    // MARK: - Time-Lapse Section

    private var timeLapseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Time-Lapse")
                .font(.headline)

            LabeledContent("Source") {
                Picker("", selection: $settings.timeLapseSource) {
                    ForEach(TimeLapseSource.allCases) { source in
                        Text(source.title).tag(source)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 260)
            }
            .labeledContentStyle(.rightAligned)

            TimeIntervalFields(
                title: "Repeat every",
                hours: $settings.timeLapseIntervalHours,
                minutes: $settings.timeLapseIntervalMinutes,
                seconds: $settings.timeLapseIntervalSeconds
            )

            TimeIntervalFields(
                title: "Repeat for",
                hours: $settings.timeLapseDurationHours,
                minutes: $settings.timeLapseDurationMinutes,
                seconds: $settings.timeLapseDurationSeconds
            )
        }
    }

    // MARK: - Shortcuts Section

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Shortcuts")
                .font(.headline)

            shortcutRecorderRow(
                label: "Capture full screen",
                name: .captureFullScreen
            )

            shortcutRecorderRow(
                label: "Capture region",
                name: .captureRegion
            )

            shortcutRecorderRow(
                label: "Capture last region",
                name: .captureLastRegion
            )

            shortcutRecorderRow(
                label: "Start time-lapse",
                name: .startTimeLapse
            )

            shortcutRecorderRow(
                label: "Stop time-lapse",
                name: .stopTimeLapse
            )
        }
    }

    private func shortcutRecorderRow(label: String, name: KeyboardShortcuts.Name) -> some View {
        LabeledContent(label) {
            HStack(spacing: 8) {
                Button {
                    KeyboardShortcuts.reset(name)
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .tooltip("Click to reset to default")

                KeyboardShortcuts.Recorder(for: name)
                    .frame(width: 160)
                    .tooltip("Click to edit")
            }
        }
        .labeledContentStyle(.rightAligned)
    }

    // MARK: - Helpers

    private func showFilenameHelp() {
        let alert = NSAlert()
        alert.messageText = "Filename Pattern"
        alert.informativeText = """
        Placeholders can be used inside braces, alone or combined:

        {yyyy}   — 4-digit year
        {MM}     — 2-digit month
        {dd}     — 2-digit day
        {HH}     — 2-digit hour (24h)
        {mm}     — 2-digit minute
        {ss}     — 2-digit second
        {nnnn}   — 4-digit counter
        {nnn}    — 3-digit counter

        Examples:
        GreenClipper_{yyyy}-{MM}-{dd}_{nnnn}
        GreenClipper_{yyyyMMdd}_{HHmmss}
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private func chooseSaveFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"

        if panel.runModal() == .OK, let url = panel.url {
            settings.saveFolder = url.path
        }
    }
}

// MARK: - Custom LabeledContentStyles

struct HiddenLabelLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            Spacer()
                .frame(width: 100)
            configuration.content
        }
    }
}

extension LabeledContentStyle where Self == HiddenLabelLabeledContentStyle {
    static var customLabelHidden: HiddenLabelLabeledContentStyle { HiddenLabelLabeledContentStyle() }
}

struct RightAlignedLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
            Spacer(minLength: 12)
            configuration.content
        }
    }
}

extension LabeledContentStyle where Self == RightAlignedLabeledContentStyle {
    static var rightAligned: RightAlignedLabeledContentStyle { RightAlignedLabeledContentStyle() }
}

// MARK: - Time-Lapse Field Helpers

struct TimeIntervalFields: View {
    let title: String
    @Binding var hours: Int
    @Binding var minutes: Int
    @Binding var seconds: Int

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                TimeComponentField(value: $hours, label: "hours", range: 0...99)
                TimeComponentField(value: $minutes, label: "minutes", range: 0...59)
                TimeComponentField(value: $seconds, label: "seconds", range: 0...59)
            }
        }
        .labeledContentStyle(.rightAligned)
    }
}

struct TimeComponentField: View {
    @Binding var value: Int
    let label: String
    let range: ClosedRange<Int>

    private var clampedBinding: Binding<Int> {
        Binding(
            get: { value },
            set: { value = min(max($0, range.lowerBound), range.upperBound) }
        )
    }

    var body: some View {
        HStack(spacing: 4) {
            TextField("", value: clampedBinding, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 50)
                .multilineTextAlignment(.center)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: true, vertical: false)
        }
    }
}
