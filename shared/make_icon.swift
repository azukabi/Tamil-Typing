// Draws the app icon: make_icon out.png size [mac|full]
import AppKit
let a = CommandLine.arguments, n = Int(a[2])!, mac = a.count > 3 && a[3] == "mac", s = CGFloat(n)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let r = mac ? NSRect(x: s*0.1, y: s*0.1, width: s*0.8, height: s*0.8) : NSRect(x: 0, y: 0, width: s, height: s)
NSColor(srgbRed: 0.70, green: 0.15, blue: 0.12, alpha: 1).setFill()
(mac ? NSBezierPath(roundedRect: r, xRadius: r.width*0.225, yRadius: r.width*0.225) : NSBezierPath(rect: r)).fill()
func draw(_ t: String, _ size: CGFloat, _ cx: CGFloat, _ cy: CGFloat, _ alpha: CGFloat) {
  let str = NSAttributedString(string: t, attributes: [.font: NSFont.systemFont(ofSize: size, weight: .bold), .foregroundColor: NSColor.white.withAlphaComponent(alpha)])
  let b = str.boundingRect(with: .zero, options: [.usesDeviceMetrics])
  str.draw(with: NSRect(x: cx - b.midX, y: cy - b.midY, width: 0, height: 0), options: [])
}
let w = r.width
draw("அ", w*0.46, r.minX + w*0.42, r.minY + w*0.57, 1)
draw("A", w*0.24, r.minX + w*0.74, r.minY + w*0.30, 0.85)
NSGraphicsContext.current?.flushGraphics()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
