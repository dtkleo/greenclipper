import SwiftUI
import AppKit
import MarkdownUI

struct AboutView: View {
    var onExpansionChanged: ((Bool) -> Void)?

    @State private var readmeContent: String = ""
    @State private var showReadme = false

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "scissors")
                .font(.system(size: 64))
                .foregroundColor(.green)

            Text("GreenClipper")
                .font(.system(size: 24, weight: .semibold))

            VStack(spacing: 4) {
                Text("Version 0.2606.01")
                Text("Licence: MIT")
                Text("Author: David Leo")
            }
            .font(.system(size: 13))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)

            Button(showReadme ? "Hide README" : "Show README") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showReadme.toggle()
                }
                if showReadme && readmeContent.isEmpty {
                    loadReadme()
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .padding(.top, 8)

            if showReadme {
                readmePanel
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(32)
        .frame(width: 600)
        .onChange(of: showReadme) { newValue in
            onExpansionChanged?(newValue)
        }
    }

    private var readmePanel: some View {
        ScrollView {
            Markdown(readmeContent)
                .markdownTheme(.gitHub)
                .textSelection(.enabled)
                .padding(12)
        }
        .frame(height: 300)
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }

    private func loadReadme() {
        let fileManager = FileManager.default
        var candidates: [URL] = []

        // 1. Source-tree location (works in Xcode and `swift build` because
        //    #filePath is the compile-time source path, not the DerivedData
        //    executable path).
        let sourceFile = URL(fileURLWithPath: #filePath)
        let projectRoot = sourceFile
            .deletingLastPathComponent() // Sources/GreenClipper
            .deletingLastPathComponent() // Sources
            .deletingLastPathComponent() // project root
        candidates.append(projectRoot)

        // 2. Current working directory (works when running `swift run`).
        candidates.append(URL(fileURLWithPath: fileManager.currentDirectoryPath))

        // 3. Directories above the executable (fallback for bundled apps).
        if let executableURL = Bundle.main.executableURL {
            let resolvedPath = (try? fileManager.destinationOfSymbolicLink(atPath: executableURL.path)) ?? executableURL.path
            let resolvedURL = URL(fileURLWithPath: resolvedPath)
            var url = resolvedURL.deletingLastPathComponent()
            for _ in 0..<8 {
                candidates.append(url)
                url.deleteLastPathComponent()
            }
        }

        for dir in candidates {
            let readmeURL = dir.appendingPathComponent("README.md")
            if fileManager.fileExists(atPath: readmeURL.path) {
                readmeContent = (try? String(contentsOf: readmeURL, encoding: .utf8)) ?? "Could not load README.md"
                return
            }
        }

        readmeContent = "README.md not found. Searched:\n" + candidates.map { $0.path }.joined(separator: "\n")
    }
}
