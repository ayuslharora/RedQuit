// Draws the 1024 px icon: the red window button with a power symbol cut into it.
import AppKit
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func c(_ h: Int, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16 & 255)/255, green: CGFloat(h >> 8 & 255)/255, blue: CGFloat(h & 255)/255, alpha: a) }
func shadow(_ col: NSColor, _ blur: CGFloat, _ dy: CGFloat) { let s = NSShadow(); s.shadowColor = col; s.shadowBlurRadius = blur; s.shadowOffset = NSSize(width: 0, height: dy); s.set() }
func saved(_ f: () -> Void) { NSGraphicsContext.saveGraphicsState(); f(); NSGraphicsContext.restoreGraphicsState() }
let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
saved { shadow(c(0, 0.35), 24, -10); c(0x1B1B20).setFill(); tile.fill() }
NSGradient(starting: c(0x35353D), ending: c(0x131317))!.draw(in: tile, angle: -90)
saved { tile.addClip(); NSGradient(starting: c(0xFF453A, 0.42), ending: c(0xFF453A, 0))!.draw(fromCenter: NSPoint(x: 512, y: 512), radius: 200, toCenter: NSPoint(x: 512, y: 512), radius: 430, options: []) }
let ball = NSBezierPath(ovalIn: NSRect(x: 242, y: 242, width: 540, height: 540))
saved { shadow(c(0, 0.5), 40, -18); c(0xE0352B).setFill(); ball.fill() }
NSGradient(starting: c(0xFF7A6E), ending: c(0xE5322A))!.draw(in: ball, angle: -90)
c(0xFFFFFF, 0.28).setStroke(); let rim = NSBezierPath(ovalIn: NSRect(x: 246, y: 246, width: 532, height: 532)); rim.lineWidth = 6; rim.stroke()
let power = NSBezierPath(); power.lineWidth = 50; power.lineCapStyle = .round
power.appendArc(withCenter: NSPoint(x: 512, y: 498), radius: 134, startAngle: 128, endAngle: 52, clockwise: false)
power.move(to: NSPoint(x: 512, y: 520)); power.line(to: NSPoint(x: 512, y: 660))
c(0x5E0A06).setStroke(); power.stroke()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
