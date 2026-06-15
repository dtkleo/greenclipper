import Foundation
import AppKit

enum ImageFormat: String, CaseIterable, Identifiable {
    case png = "png"
    case jpeg = "jpg"

    var id: String { rawValue }

    var utType: String {
        switch self {
        case .png: return "public.png"
        case .jpeg: return "public.jpeg"
        }
    }

    var fileExtension: String { rawValue }
}

enum JPEGQuality: Int, CaseIterable, Identifiable {
    case low = 60
    case medium = 80
    case high = 90

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
}

final class Settings: ObservableObject {
    static let shared = Settings()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let saveFolder = "saveFolder"
        static let filenamePattern = "filenamePattern"
        static let imageFormat = "imageFormat"
        static let jpegQuality = "jpegQuality"
        static let copyToClipboard = "copyToClipboard"
        static let playSound = "playSound"
        static let showDockIcon = "showDockIcon"
        static let lastCaptureRect = "lastCaptureRect"
        static let captureCounter = "captureCounter"
    }

    @Published var saveFolder: String {
        didSet { defaults.set(saveFolder, forKey: Keys.saveFolder) }
    }

    @Published var filenamePattern: String {
        didSet { defaults.set(filenamePattern, forKey: Keys.filenamePattern) }
    }

    @Published var imageFormat: ImageFormat {
        didSet { defaults.set(imageFormat.rawValue, forKey: Keys.imageFormat) }
    }

    @Published var jpegQuality: JPEGQuality {
        didSet { defaults.set(jpegQuality.rawValue, forKey: Keys.jpegQuality) }
    }

    @Published var copyToClipboard: Bool {
        didSet { defaults.set(copyToClipboard, forKey: Keys.copyToClipboard) }
    }

    @Published var playSound: Bool {
        didSet { defaults.set(playSound, forKey: Keys.playSound) }
    }

    @Published var showDockIcon: Bool {
        didSet { defaults.set(showDockIcon, forKey: Keys.showDockIcon) }
    }

    var lastCaptureRect: CGRect? {
        get {
            guard let dict = defaults.dictionary(forKey: Keys.lastCaptureRect) else { return nil }
            guard let x = dict["x"] as? CGFloat,
                  let y = dict["y"] as? CGFloat,
                  let width = dict["width"] as? CGFloat,
                  let height = dict["height"] as? CGFloat else { return nil }
            return CGRect(x: x, y: y, width: width, height: height)
        }
        set {
            if let rect = newValue {
                defaults.set([
                    "x": rect.origin.x,
                    "y": rect.origin.y,
                    "width": rect.width,
                    "height": rect.height
                ], forKey: Keys.lastCaptureRect)
            } else {
                defaults.removeObject(forKey: Keys.lastCaptureRect)
            }
        }
    }

    var captureCounter: Int {
        get { defaults.integer(forKey: Keys.captureCounter) }
        set { defaults.set(newValue, forKey: Keys.captureCounter) }
    }

    private init() {
        self.saveFolder = defaults.string(forKey: Keys.saveFolder) ?? FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first?.path ?? NSHomeDirectory()
        self.filenamePattern = defaults.string(forKey: Keys.filenamePattern) ?? "GreenClipper_{yyyy-MM-dd}_{nnn}"
        self.imageFormat = ImageFormat(rawValue: defaults.string(forKey: Keys.imageFormat) ?? "png") ?? .png
        self.jpegQuality = JPEGQuality(rawValue: defaults.integer(forKey: Keys.jpegQuality)) ?? .high
        self.copyToClipboard = defaults.object(forKey: Keys.copyToClipboard) as? Bool ?? true
        self.playSound = defaults.object(forKey: Keys.playSound) as? Bool ?? true
        self.showDockIcon = defaults.object(forKey: Keys.showDockIcon) as? Bool ?? false
    }
}
