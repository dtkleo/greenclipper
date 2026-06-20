import AppKit
import Combine
import SwiftUI

final class TimeLapseController: ObservableObject {
    static let shared = TimeLapseController()

    private let captureManager = CaptureManager()
    private let soundManager = SoundManager()
    private var timer: Timer?
    private var elapsedSeconds = 0
    private var intervalSeconds = 0
    private var durationSeconds = 0

    @Published var isRunning = false
    @Published private(set) var capturedCount = 0

    private init() {}

    func start() {
        guard !isRunning else { return }

        let settings = Settings.shared
        intervalSeconds = settings.timeLapseIntervalHours * 3600
            + settings.timeLapseIntervalMinutes * 60
            + settings.timeLapseIntervalSeconds
        durationSeconds = settings.timeLapseDurationHours * 3600
            + settings.timeLapseDurationMinutes * 60
            + settings.timeLapseDurationSeconds

        guard intervalSeconds > 0 else {
            showError(message: "The \"Repeat every\" interval must be greater than 0.")
            return
        }

        guard durationSeconds > 0 else {
            showError(message: "The \"Repeat for\" duration must be greater than 0.")
            return
        }

        if settings.timeLapseSource == .setRegion && Settings.shared.lastCaptureRect == nil {
            RegionSelectorWindow.show { [weak self] rect in
                guard let self = self else { return }
                if let rect = rect {
                    Settings.shared.lastCaptureRect = rect
                    self.beginScheduling()
                } else {
                    Settings.shared.timeLapseSource = .fullScreen
                }
            }
        } else if settings.timeLapseSource == .lastRegion && Settings.shared.lastCaptureRect == nil {
            showError(message: "No previous region has been captured yet. Use Capture Region or Set Region first.")
        } else {
            beginScheduling()
        }
    }

    private func beginScheduling() {
        elapsedSeconds = 0
        capturedCount = 0
        isRunning = true

        capture()

        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(intervalSeconds), repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        elapsedSeconds += intervalSeconds
        guard elapsedSeconds <= durationSeconds else {
            stop()
            return
        }
        capture()
    }

    private func capture() {
        switch Settings.shared.timeLapseSource {
        case .fullScreen:
            captureManager.captureFullScreen { [weak self] result in
                self?.handleResult(result)
            }
        case .lastRegion, .setRegion:
            captureManager.captureLastRegion { [weak self] result in
                self?.handleResult(result)
            }
        }
    }

    private func handleResult(_ result: CaptureResult) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            switch result {
            case .success(let capture):
                Settings.shared.lastCaptureRect = capture.rect
                self.export(image: capture.image)
                self.capturedCount += 1
                self.soundManager.playCaptureSound()
            case .failure(let error):
                self.showError(message: error.localizedDescription)
                self.stop()
            }
        }
    }

    private func export(image: NSImage) {
        let settings = Settings.shared
        if settings.copyToClipboard {
            ClipboardExporter.copy(image: image)
        }
        do {
            try FileSaver.save(image: image, settings: settings)
        } catch {
            showError(message: error.localizedDescription)
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isRunning = false
    }

    private func showError(message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "GreenClipper Time-Lapse"
            alert.informativeText = message
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }
}
