import Cocoa
// args: title, hue, minWidth, applyDelayMs
let a = CommandLine.arguments
final class D: NSObject, NSApplicationDelegate, NSWindowDelegate {
  var w: NSWindow!; let l = NSTextField(labelWithString: ""); let delay = Double(a[4])! / 1000
  func applicationDidFinishLaunching(_ n: Notification) {
    w = NSWindow(contentRect: NSRect(x: 600, y: 400, width: 1000, height: 700), styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
    w.title = a[1]; w.minSize = NSSize(width: Double(a[3])!, height: 300); w.isReleasedWhenClosed = false
    w.backgroundColor = NSColor(calibratedHue: Double(a[2])!, saturation: 0.55, brightness: 0.75, alpha: 1)
    l.font = .monospacedDigitSystemFont(ofSize: 72, weight: .bold); l.textColor = .white; l.alignment = .center
    l.frame = NSRect(x: 0, y: 300, width: 1000, height: 200); l.autoresizingMask = [.width, .minYMargin, .maxYMargin]; l.maximumNumberOfLines = 2
    w.contentView!.addSubview(l); w.delegate = self; show()
    w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
  }
  func show() { l.stringValue = "\(a[1])\n\(Int(w.frame.width)) px" }
  func windowDidResize(_ n: Notification) { show(); if delay > 0 { Thread.sleep(forTimeInterval: delay) } }
}
let d = D(); let app = NSApplication.shared; app.setActivationPolicy(.regular); app.delegate = d; app.run()
