// Draws the menu-bar glyph, a small gauge, in its four states: an arc, and
// a needle on calm, busy or overloaded (none while it is too early). Black
// on transparent: macOS draws template images in the menu bar's own colour.
// Run: swift tool/make_tray_icons.swift app/assets/tray
import AppKit

let folder = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
// 18 pt at 2x. Drawn on an 18-unit grid, y down, like the design file.
let pixels = 36.0
let unit = pixels / 18

func draw(_ name: String, needle: Double?, boldEnd: Bool) {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(pixels), pixelsHigh: Int(pixels),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let context = NSGraphicsContext.current!.cgContext
  // y down, in grid units.
  context.translateBy(x: 0, y: pixels)
  context.scaleBy(x: unit, y: -unit)
  context.setStrokeColor(CGColor(gray: 0, alpha: 1))
  context.setFillColor(CGColor(gray: 0, alpha: 1))
  context.setLineCap(.round)

  let centre = CGPoint(x: 9, y: 13)
  func point(_ degrees: Double, _ radius: Double) -> CGPoint {
    let r = degrees * .pi / 180
    return CGPoint(x: centre.x + radius * cos(r), y: centre.y - radius * sin(r))
  }
  func arc(from: Double, to: Double, width: Double) {
    context.setLineWidth(width)
    let path = CGMutablePath()
    path.move(to: point(from, 7))
    for step in 1...36 {
      path.addLine(to: point(from + (to - from) * Double(step) / 36, 7))
    }
    context.addPath(path)
    context.strokePath()
  }
  arc(from: 180, to: 0, width: 1.6)
  if boldEnd { arc(from: 60, to: 0, width: 3.2) }
  if let needle {
    context.setLineWidth(1.8)
    context.move(to: centre)
    context.addLine(to: point(needle, 6))
    context.strokePath()
    context.fillEllipse(in: CGRect(x: 9 - 1.3, y: 13 - 1.3, width: 2.6, height: 2.6))
  }
  NSGraphicsContext.restoreGraphicsState()
  let data = rep.representation(using: .png, properties: [:])!
  try! data.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
}

draw("early", needle: nil, boldEnd: false)
draw("calm", needle: 150, boldEnd: false)
draw("busy", needle: 90, boldEnd: false)
draw("overloaded", needle: 30, boldEnd: true)
