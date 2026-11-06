// Draws the app icon: the menu bar's gauge on a macOS tile, three zones from
// calm to overloaded and the needle up, as in the app.
// Run: swift tool/make_icon.swift <out.png> [paper|night|blue]
import AppKit

let size = 1024.0
let style = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "paper"

func rgb(_ hex: UInt32, _ alpha: Double = 1) -> CGColor {
  CGColor(
    red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
    blue: Double(hex & 0xFF) / 255, alpha: alpha)
}

// Tile gradient (top, bottom), the three zones, the needle.
let palette: (top: CGColor, bottom: CGColor, zones: [CGColor], needle: CGColor) = switch style {
case "night":
  (rgb(0x1F3047), rgb(0x0E1620), [rgb(0x2E557F), rgb(0x5E9BE0), rgb(0xB3D6FB)], rgb(0xF3F4F6))
case "blue":
  (rgb(0x4A86DC), rgb(0x1A4386), [rgb(0xFFFFFF, 0.45), rgb(0xFFFFFF), rgb(0xFFFFFF, 0.45)],
   rgb(0xFFFFFF))
default:
  (rgb(0xFCFCFB), rgb(0xE9ECF1), [rgb(0x7FAEE8), rgb(0x3F7AD0), rgb(0x1A4386)], rgb(0x111827))
}

let rep = NSBitmapImageRep(
  bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let context = NSGraphicsContext.current!.cgContext

// macOS icon grid: an 824 pt tile centred on a 1024 canvas.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let shape = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: CGColor(gray: 0, alpha: 0.28))
context.addPath(shape)
context.setFillColor(palette.bottom)
context.fillPath()
context.restoreGState()

context.saveGState()
context.addPath(shape)
context.clip()
let gradient = CGGradient(
  colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [palette.top, palette.bottom] as CFArray,
  locations: [0, 1])!
context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
context.restoreGState()

// The gauge, y up: centre a little below the middle, so the half dial sits
// centred in the tile. Round ends reach stroke/2 past each end (about 9.8°
// here), so zones 24° apart leave a clear gap, as in the app.
let centre = CGPoint(x: 512, y: 400)
let radius = 270.0
let stroke = 92.0
let zones: [(Double, Double)] = [(175, 134.3), (110.3, 69.7), (45.7, 5)]
context.setLineCap(.round)
context.setLineWidth(stroke)
for (i, (from, to)) in zones.enumerated() {
  context.setStrokeColor(palette.zones[i])
  context.addArc(
    center: centre, radius: radius, startAngle: from * .pi / 180, endAngle: to * .pi / 180,
    clockwise: true)
  context.strokePath()
}
context.setStrokeColor(palette.needle)
context.setFillColor(palette.needle)
context.setLineWidth(46)
context.move(to: centre)
context.addLine(to: CGPoint(x: centre.x, y: centre.y + 180))
context.strokePath()
context.fillEllipse(in: CGRect(x: centre.x - 50, y: centre.y - 50, width: 100, height: 100))

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
