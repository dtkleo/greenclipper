import AppKit
import UniformTypeIdentifiers

enum FileSaveError: Error, LocalizedError {
    case cannotCreateBitmap
    case cannotCreateData
    case invalidSaveFolder
    case writeFailed(Error)

    var errorDescription: String? {
        switch self {
        case .cannotCreateBitmap:
            return "Could not create a bitmap representation of the image."
        case .cannotCreateData:
            return "Could not encode the image to the selected format."
        case .invalidSaveFolder:
            return "The selected save folder does not exist."
        case .writeFailed(let error):
            return "Failed to write file: \(error.localizedDescription)"
        }
    }
}

struct FileSaver {

    static func save(image: NSImage, settings: Settings) throws {
        let folderURL = URL(fileURLWithPath: settings.saveFolder)
        guard FileManager.default.fileExists(atPath: folderURL.path) else {
            throw FileSaveError.invalidSaveFolder
        }

        let filename = generateFilename(pattern: settings.filenamePattern, counter: settings.captureCounter)
        settings.captureCounter += 1

        let fileURL = folderURL.appendingPathComponent(filename).appendingPathExtension(settings.imageFormat.fileExtension)
        let data = try encode(image: image, format: settings.imageFormat, settings: settings)
        do {
            try data.write(to: fileURL)
        } catch {
            throw FileSaveError.writeFailed(error)
        }
    }

    private static func encode(image: NSImage, format: ImageFormat, settings: Settings) throws -> Data {
        // Prefer the bitmap representation that already carries the captured
        // pixels. Falling back to image.cgImage(...) can create a resampled
        // image depending on the NSImage's size and backing scale.
        let bitmap: NSBitmapImageRep
        if let existingBitmap = image.representations.first as? NSBitmapImageRep {
            bitmap = existingBitmap
        } else if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            bitmap = NSBitmapImageRep(cgImage: cgImage)
        } else {
            throw FileSaveError.cannotCreateBitmap
        }

        let fileType: NSBitmapImageRep.FileType
        let properties: [NSBitmapImageRep.PropertyKey: Any]

        switch format {
        case .png:
            fileType = .png
            properties = [:]
        case .jpeg:
            fileType = .jpeg
            properties = [.compressionFactor: Double(settings.jpegQuality.rawValue) / 100.0]
        }

        guard let data = bitmap.representation(using: fileType, properties: properties) else {
            throw FileSaveError.cannotCreateData
        }
        return data
    }

    static func generateFilename(pattern: String, counter: Int) -> String {
        let now = Date()
        let calendar = Calendar.current

        let replacements: [String: String] = [
            "yyyy": String(format: "%04d", calendar.component(.year, from: now)),
            "MM": String(format: "%02d", calendar.component(.month, from: now)),
            "dd": String(format: "%02d", calendar.component(.day, from: now)),
            "HH": String(format: "%02d", calendar.component(.hour, from: now)),
            "mm": String(format: "%02d", calendar.component(.minute, from: now)),
            "ss": String(format: "%02d", calendar.component(.second, from: now)),
            "nnnn": String(format: "%04d", counter),
            "nnn": String(format: "%03d", counter)
        ]

        var result = pattern
        let regex = try! NSRegularExpression(pattern: "\\{([^}]*)\\}", options: [])
        let matches = regex.matches(in: result, options: [], range: NSRange(location: 0, length: result.utf16.count))

        // Process matches in reverse so string ranges stay valid as we mutate the string.
        for match in matches.reversed() {
            let fullRange = match.range(at: 0)
            let contentRange = match.range(at: 1)
            guard let contentSwiftRange = Range(contentRange, in: result) else { continue }

            let content = String(result[contentSwiftRange])
            var replaced = content
            // Replace longer placeholders first so e.g. {nnnn} is not partially
            // consumed by the {nnn} rule.
            for (key, value) in replacements.sorted(by: { $0.key.count > $1.key.count }) {
                replaced = replaced.replacingOccurrences(of: key, with: value)
            }

            if let fullSwiftRange = Range(fullRange, in: result) {
                result.replaceSubrange(fullSwiftRange, with: replaced)
            }
        }

        // Remove any extension the user may have typed; we append the correct one.
        result = (result as NSString).deletingPathExtension
        return result
    }
}
