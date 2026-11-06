// Draws the disk image window's background: a quiet light page, an arrow
// from the app to Applications, and one line saying what to do. 640 × 440 pt,
// written at 1x and 2x for `tiffutil -cathidpicheck`.
// Run: swift tool/make_dmg_background.swift <out folder>
import AppKit

let folder = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let width = 640.0
let height = 440.0

func rgb(_ hex: UInt32) -> NSColor {
  NSColor(
    red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
    blue: Double(hex & 0xFF) / 255, alpha: 1)
}

func draw(scale: Double, to name: String) {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: width, height: height)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

  NSGradient(starting: rgb(0xFCFCFB), ending: rgb(0xE9ECF1))!
    .draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: -90)

  // Icons sit at x 170 and 470, 200 from the top (set in tool/make_dmg.sh):
  // the arrow runs between them, at their centre line. The line of text is
  // at the top: a Finder showing its tab bar draws the icons lower.
  let y = height - 200
  let arrow = NSBezierPath()
  arrow.move(to: NSPoint(x: 262, y: y))
  arrow.line(to: NSPoint(x: 372, y: y))
  arrow.lineWidth = 6
  arrow.lineCapStyle = .round
  rgb(0x3F7AD0).setStroke()
  arrow.stroke()
  let head = NSBezierPath()
  head.move(to: NSPoint(x: 356, y: y + 16))
  head.line(to: NSPoint(x: 376, y: y))
  head.line(to: NSPoint(x: 356, y: y - 16))
  head.lineWidth = 6
  head.lineCapStyle = .round
  head.lineJoinStyle = .round
  head.stroke()

  let text = "Drag Unswitch into Applications" as NSString
  let style = NSMutableParagraphStyle()
  style.alignment = .center
  let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 17, weight: .semibold),
    .foregroundColor: rgb(0x111827),
    .paragraphStyle: style,
  ]
  text.draw(in: NSRect(x: 0, y: height - 78, width: width, height: 26), withAttributes: attributes)

  NSGraphicsContext.restoreGraphicsState()
  try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "\(folder)/\(name)"))
}

draw(scale: 1, to: "background.png")
draw(scale: 2, to: "background@2x.png")
