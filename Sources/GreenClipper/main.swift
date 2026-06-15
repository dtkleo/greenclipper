import AppKit

// Start the application manually so we can control the activation policy
// (dock icon vs. accessory/menu-bar-only) at runtime.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
