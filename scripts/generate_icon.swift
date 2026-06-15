import AppKit

let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)

image.lockFocus()

// White rounded-rect background
let background = NSBezierPath(roundedRect: NSRect(x: 40, y: 40, width: size.width - 80, height: size.height - 80), xRadius: 180, yRadius: 180)
NSColor.white.setFill()
background.fill()

// Green scissors SF Symbol
let green = NSColor(red: 0.16, green: 0.70, blue: 0.24, alpha: 1.0)
let config = NSImage.SymbolConfiguration(pointSize: 600, weight: .regular)
    .applying(.init(paletteColors: [green]))
if let symbol = NSImage(systemSymbolName: "scissors", accessibilityDescription: nil)?.withSymbolConfiguration(config) {
    let symbolSize = symbol.size
    let rect = NSRect(
        x: (size.width - symbolSize.width) / 2,
        y: (size.height - symbolSize.height) / 2 - 20,
        width: symbolSize.width,
        height: symbolSize.height
    )
    symbol.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
}

image.unlockFocus()

// Save PNG
if let tiff = image.tiffRepresentation,
   let bitmap = NSBitmapImageRep(data: tiff),
   let png = bitmap.representation(using: .png, properties: [:]) {
    let url = URL(fileURLWithPath: "scripts/icon_1024.png")
    try? png.write(to: url)
    print("Saved \(url.path)")
}
