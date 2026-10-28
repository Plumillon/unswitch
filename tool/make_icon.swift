// Draws the app icon: one calm ring on a warm off-white tile, the menu
// bar's resting glyph. Run: swift tool/make_icon.swift <out.png>
import AppKit

let size = 1024.0
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
let context = NSGraphicsContext.current!.cgContext

// macOS icon grid: an 824 pt tile centred on a 1024 canvas.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let shape = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -10), blur: 28,
                  color: CGColor(gray: 0, alpha: 0.28))
context.addPath(shape)
context.setFillColor(CGColor(red: 0.988, green: 0.988, blue: 0.984, alpha: 1))
context.fillPath()
context.restoreGState()

context.saveGState()
context.addPath(shape)
context.clip()
let paper = CGGradient(
  colorsSpace: CGColorSpaceCreateDeviceRGB(),
  colors: [
    CGColor(red: 0.988, green: 0.988, blue: 0.984, alpha: 1),
    CGColor(red: 0.925, green: 0.922, blue: 0.898, alpha: 1),
  ] as CFArray,
  locations: [0, 1])!
context.drawLinearGradient(paper, start: CGPoint(x: 512, y: 924),
                           end: CGPoint(x: 512, y: 100), options: [])
context.restoreGState()

// The ring (#2A78D6, the palette's middle blue) and a quiet centre (#86B6EF).
let blue = CGColor(red: 0x2A / 255.0, green: 0x78 / 255.0, blue: 0xD6 / 255.0, alpha: 1)
context.setStrokeColor(blue)
context.setLineWidth(64)
context.strokeEllipse(in: CGRect(x: 512 - 230, y: 512 - 230, width: 460, height: 460))
context.setFillColor(CGColor(red: 0x86 / 255.0, green: 0xB6 / 255.0, blue: 0xEF / 255.0, alpha: 1))
context.fillEllipse(in: CGRect(x: 512 - 62, y: 512 - 62, width: 124, height: 124))

image.unlockFocus()
let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
// Force 1024 px whatever the screen scale.
rep.size = NSSize(width: size, height: size)
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
