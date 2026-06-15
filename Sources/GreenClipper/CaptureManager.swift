import AppKit
import CoreGraphics
import ScreenCaptureKit

enum CaptureError: Error, LocalizedError {
    case noDisplayFound
    case captureFailed(String)
    case noLastRegion
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .noDisplayFound:
            return "No display was found to capture."
        case .captureFailed(let message):
            return "Capture failed: \(message)"
        case .noLastRegion:
            return "No previous region has been captured yet."
        case .permissionDenied:
            return "Screen Recording permission is required. Enable it in System Settings → Privacy & Security."
        }
    }
}

typealias CaptureResult = Result<(image: NSImage, rect: CGRect), CaptureError>

final class CaptureManager {

    func captureFullScreen(completion: @escaping (CaptureResult) -> Void) {
        // Capture the display that currently contains the mouse cursor.
        guard let screen = screenUnderMouse() ?? NSScreen.main else {
            completion(.failure(.noDisplayFound))
            return
        }
        if #available(macOS 14.0, *) {
            captureDisplay(screen, cropTo: nil, completion: completion)
        } else {
            captureWithCoreGraphics(screen.frame, completion: completion)
        }
    }

    func captureLastRegion(completion: @escaping (CaptureResult) -> Void) {
        guard let rect = Settings.shared.lastCaptureRect else {
            completion(.failure(.noLastRegion))
            return
        }
        captureRegion(rect, completion: completion)
    }

    func captureRegion(_ rect: CGRect, completion: @escaping (CaptureResult) -> Void) {
        guard let screen = screenContaining(rect) ?? NSScreen.main else {
            completion(.failure(.noDisplayFound))
            return
        }
        if #available(macOS 14.0, *) {
            // Capture the whole display and crop to the selected region.
            // This avoids the partial-region scaling issues of ScreenCaptureKit
            // and the hangs seen with CGWindowListCreateImage on macOS 26.
            captureDisplay(screen, cropTo: rect, completion: completion)
        } else {
            captureWithCoreGraphics(rect, completion: completion)
        }
    }

    @available(macOS 14.0, *)
    private func captureDisplay(_ screen: NSScreen, cropTo rect: CGRect?, completion: @escaping (CaptureResult) -> Void) {
        Task {
            do {
                let content = try await SCShareableContent.current
                guard let display = displayMatching(screen: screen, in: content) else {
                    DispatchQueue.main.async { completion(.failure(.noDisplayFound)) }
                    return
                }

                let scale = screen.backingScaleFactor
                let filter = SCContentFilter(display: display, excludingWindows: [])
                let config = SCStreamConfiguration()
                let pixelWidth = Int((display.frame.width * scale).rounded())
                let pixelHeight = Int((display.frame.height * scale).rounded())
                config.width = pixelWidth
                config.height = pixelHeight
                config.captureResolution = .best
                config.scalesToFit = false

                let fullImage = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)

                let finalImage: CGImage
                let finalRect: CGRect
                if let cropRect = rect {
                    // The selection rect is in Core Graphics screen coords (bottom-left
                    // origin), but the CGImage returned by ScreenCaptureKit uses a
                    // top-left origin. Flip the Y axis so the crop matches the
                    // dragged selection.
                    let displayRelativeY = cropRect.origin.y - display.frame.origin.y
                    let cropX = (cropRect.origin.x - display.frame.origin.x) * scale
                    let cropY = (display.frame.height - displayRelativeY - cropRect.height) * scale
                    let cropWidth = cropRect.width * scale
                    let cropHeight = cropRect.height * scale
                    let pixelCropRect = CGRect(x: cropX, y: cropY, width: cropWidth, height: cropHeight)
                    guard let cropped = fullImage.cropping(to: pixelCropRect) else {
                        DispatchQueue.main.async { completion(.failure(.captureFailed("Could not crop to selected region."))) }
                        return
                    }
                    finalImage = cropped
                    finalRect = cropRect
                } else {
                    finalImage = fullImage
                    finalRect = screen.frame
                }

                let bitmapRep = NSBitmapImageRep(cgImage: finalImage)
                bitmapRep.size = finalRect.size
                let nsImage = NSImage(size: finalRect.size)
                nsImage.addRepresentation(bitmapRep)
                DispatchQueue.main.async { completion(.success((image: nsImage, rect: finalRect))) }
            } catch {
                DispatchQueue.main.async { completion(.failure(.captureFailed(error.localizedDescription))) }
            }
        }
    }

    private func captureWithCoreGraphics(_ rect: CGRect, completion: @escaping (CaptureResult) -> Void) {
        guard let imageRef = CGWindowListCreateImage(
            rect,
            .optionOnScreenOnly,
            kCGNullWindowID,
            .bestResolution
        ) else {
            completion(.failure(.captureFailed("CGWindowListCreateImage returned nil. Check Screen Recording permission.")))
            return
        }

        let bitmapRep = NSBitmapImageRep(cgImage: imageRef)
        bitmapRep.size = rect.size
        let nsImage = NSImage(size: rect.size)
        nsImage.addRepresentation(bitmapRep)
        completion(.success((image: nsImage, rect: rect)))
    }

    /// Find the NSScreen that contains the centre of the given rect.
    private func screenContaining(_ rect: CGRect) -> NSScreen? {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        return NSScreen.screens.first { $0.frame.contains(center) }
    }

    /// Find the NSScreen that currently contains the mouse cursor.
    private func screenUnderMouse() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouseLocation) }
    }

    @available(macOS 14.0, *)
    private func displayMatching(screen: NSScreen, in content: SCShareableContent) -> SCDisplay? {
        guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        let targetID = CGDirectDisplayID(screenNumber.uint32Value)
        return content.displays.first { $0.displayID == targetID }
    }
}
