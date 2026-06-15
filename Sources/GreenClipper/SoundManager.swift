import AppKit
import AudioToolbox

final class SoundManager {

    func playCaptureSound() {
        guard Settings.shared.playSound else { return }

        // Try a named system sound first; fall back to the default beep.
        if let sound = NSSound(named: "Glass") ?? NSSound(named: "Purr") {
            sound.play()
        } else {
            AudioServicesPlaySystemSound(SystemSoundID(1108)) // default camera shutter-ish sound
        }
    }
}
