import SwiftUI
import AppKit

struct AboutView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "scissors")
                .font(.system(size: 64))
                .foregroundColor(.green)

            Text("GreenClipper")
                .font(.system(size: 24, weight: .semibold))

            VStack(spacing: 4) {
                Text("Version 0.01")
                Text("Licence: MIT")
                Text("Author: David Leo")
            }
            .font(.system(size: 13))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)

            Button("Open README") {
                openReadme()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .padding(.top, 8)
        }
        .padding(32)
        .frame(width: 380)
    }

    private func openReadme() {
        guard var url = Bundle.main.executableURL else { return }

        // Search up the directory tree for README.md so it works whether the
        // executable is in .build/debug, .build/release, or an .app bundle.
        for _ in 0..<5 {
            url.deleteLastPathComponent()
            let readmeURL = url.appendingPathComponent("README.md")
            if FileManager.default.fileExists(atPath: readmeURL.path) {
                NSWorkspace.shared.open(readmeURL)
                return
            }
        }
    }
}
