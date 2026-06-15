import SwiftUI
import AppKit

struct TooltipModifier: ViewModifier {
    let text: String

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    TooltipView(text: text, frame: geometry.frame(in: .local))
                }
                .allowsHitTesting(false)
            )
    }
}

struct TooltipView: NSViewRepresentable {
    let text: String
    let frame: CGRect

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: frame)
        view.toolTip = text
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        nsView.frame = frame
        nsView.toolTip = text
    }
}

extension View {
    func tooltip(_ text: String) -> some View {
        modifier(TooltipModifier(text: text))
    }
}
