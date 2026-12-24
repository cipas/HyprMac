import Cocoa
// Holds the resize chord on two dummy windows, samples their frames and records.
// CI only: it presses real keys. args: label, dir
setbuf(stdout, nil)
let args = CommandLine.arguments, label = args[1], dir = args[2]
func now() -> Double { ProcessInfo.processInfo.systemUptime }
func nap(_ s: Double) { usleep(UInt32(s * 1e6)) }
func key(_ c: CGKeyCode, _ down: Bool, _ f: CGEventFlags = [], rep: Bool = false) {
  let e = CGEvent(keyboardEventSource: nil, virtualKey: c, keyDown: down)!
  e.flags = f; if rep { e.setIntegerValueField(.keyboardEventAutorepeat, value: 1) }
  e.post(tap: .cghidEventTap)
}
let rf: CGEventFlags = [.maskControl, .maskShift, .maskNumericPad, .maskSecondaryFn]
let F18: CGKeyCode = 79, L: CGKeyCode = 123, R: CGKeyCode = 124
func releaseAll() { for k in [L, R, F18] { key(k, false) } }
func hypr(_ c: CGKeyCode, _ f: CGEventFlags = []) { key(F18, true); nap(0.05); key(c, true, f); nap(0.05); key(c, false, f); nap(0.03); key(F18, false) }
let cursor = CGEvent(source: nil)!.location
var procs: [Process] = []
func finish(_ code: Int32, _ msg: String) -> Never {
  releaseAll(); procs.forEach { $0.terminate() }; nap(1.0)
  CGWarpMouseCursorPosition(cursor); releaseAll(); print(msg); exit(code)
}
for s in [SIGINT, SIGTERM, SIGHUP] { signal(s) { _ in releaseAll(); procs.forEach { $0.terminate() }; _exit(9) } }
func list(_ o: CGWindowListOption, _ id: CGWindowID = 0) -> [[String: Any]] { CGWindowListCopyWindowInfo(o, id) as? [[String: Any]] ?? [] }
func rect(_ d: [String: Any]) -> CGRect { CGRect(dictionaryRepresentation: d[kCGWindowBounds as String] as! CFDictionary) ?? .zero }
let screen = CGDisplayBounds(CGMainDisplayID())
print("display", screen, "post", CGPreflightPostEventAccess(), "capture", CGPreflightScreenCaptureAccess(), "trusted", AXIsProcessTrusted())
// 800 of 3008 pt in the original test. The right window redraws in 30 ms, not
// the 150 ms used on a real Mac: with 150 a hosted Mac runs into the layout
// deadline before it reaches the minimum.
let minimum = String(Int(screen.width * 0.27))
for (t, h, m, d) in [("Left", "0.58", "300", "0"), ("Right", "0.05", minimum, "30")] {
  let p = Process(); p.executableURL = URL(fileURLWithPath: dir + "/\(t).app/Contents/MacOS/\(t)"); p.arguments = [t, h, m, d]; try! p.run(); procs.append(p); nap(6.0)
}
func win(_ p: Process) -> CGWindowID? { list([.optionOnScreenOnly]).first { ($0[kCGWindowOwnerPID as String] as! Int) == Int(p.processIdentifier) && ($0[kCGWindowLayer as String] as? Int) == 0 }.map { CGWindowID($0[kCGWindowNumber as String] as! Int) } }
guard let lw = win(procs[0]), let rw = win(procs[1]) else { finish(5, "ABORT: test windows missing") }
func fr(_ w: CGWindowID) -> CGRect { list([.optionIncludingWindow], w).first.map(rect) ?? .null }
// a fresh hosted Mac can take a while to tile the second window
for _ in 0..<40 where fr(lw).maxX > fr(rw).minX + 2 { nap(0.5) }
print("tiled: L", fr(lw), "R", fr(rw))
if !(fr(lw).maxX <= fr(rw).minX + 2) { finish(6, "ABORT: not side by side") }
// click Left so it has focus
let c = CGPoint(x: fr(lw).minX + 300, y: fr(lw).midY)
for t in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: c, mouseButton: .left)!.post(tap: .cghidEventTap); nap(0.05) }
nap(1.0)
struct S { var t: Double; var l: CGRect; var r: CGRect }
var log: [S] = []; var base = now(); var samples = 0
func sample() { samples += 1; let s = S(t: now() - base, l: fr(lw), r: fr(rw)); if log.isEmpty || log.last!.l != s.l || log.last!.r != s.r { log.append(s) } }
func watch(_ s: Double) { let e = now() + s; while now() < e { sample(); nap(0.02) } }
let rec = Process(); rec.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
try? FileManager.default.removeItem(atPath: dir + "/\(label).mov")
rec.arguments = ["-v", "-x", "-V", "26", dir + "/\(label).mov"]; try! rec.run(); nap(2.5)
watch(0.5); base = now(); log = []; samples = 0
print("start wall", Date())
key(F18, true); nap(0.05); let h0 = now(); key(R, true, rf); var next = h0 + 0.25, reps = 0
while now() - h0 < 5 { if now() >= next { key(R, true, rf, rep: true); reps += 1; next += 0.033 }; if Int((now() - base) * 1000) % 20 < 8 { sample() }; nap(0.006) }
key(R, false, rf); nap(0.02); key(F18, false); let up = now() - base
watch(10)
let hold = log.filter { $0.t <= up }.count - 1, after = log.filter { $0.t > up }.count, late = log.filter { $0.t > up + 1 }
print("repeats sent \(reps), key-up at \(String(format: "%.2f", up))s, samples \(samples)")
print("changes during hold: \(hold); after key-up: \(after); later than 1s after key-up: \(late.count); last change \(String(format: "%.2f", (log.last?.t ?? 0) - up))s relative to key-up")
let settled = late.isEmpty; print(settled ? "PASS settled" : "FAIL still moving after key-up")
let end = log.last!; print("final: L \(end.l.width) R \(end.r.width)")
if settled {
  for (n, k) in [("Left", L), ("Right", R)] {
    let w0 = fr(lw).width, m = now(); hypr(k, rf); var dt: Double? = nil
    while now() - m < 3 { sample(); let w = fr(lw).width; if (n == "Left" ? w < w0 - 50 : w > w0 + 50) { dt = now() - m; break }; nap(0.01) }
    watch(1.5); print("\(dt == nil ? "FAIL" : "PASS") single \(n) press: \(w0) -> \(fr(lw).width)", dt.map { String(format: "first change %.2fs", $0) } ?? "")
  }
} else { print("SKIPPED single presses: backlog still running") }
let csv = "t_rel_keyup,left_x,left_w,right_x,right_w\n" + log.map { String(format: "%.3f,%.0f,%.0f,%.0f,%.0f", $0.t - up, $0.l.minX, $0.l.width, $0.r.minX, $0.r.width) }.joined(separator: "\n")
try! csv.write(toFile: dir + "/\(label).csv", atomically: true, encoding: .utf8)
let recEnd = now() + 30; while rec.isRunning && now() < recEnd { nap(0.2) }; if rec.isRunning { rec.interrupt() }; rec.waitUntilExit(); print("recorder exit", rec.terminationStatus)
finish(0, "done")
