import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let captureFullScreen = Self("captureFullScreen", default: .init(.eight, modifiers: [.command, .shift]))
    static let captureRegion = Self("captureRegion", default: .init(.nine, modifiers: [.command, .shift]))
    static let captureLastRegion = Self("captureLastRegion", default: .init(.zero, modifiers: [.command, .shift]))
    static let startTimeLapse = Self("startTimeLapse", default: .init(.nine, modifiers: [.command, .shift, .control]))
    static let stopTimeLapse = Self("stopTimeLapse", default: .init(.zero, modifiers: [.command, .shift, .control]))
}
