// Draws the bell for the layered app icon (App/AppIcon.icon): Apple's
// bell.slash.fill symbol alone on a clear 1024 canvas. macOS adds the tile,
// the glass and the Default, Dark, Clear and Tinted styles itself.
// Usage: swift tools/make-icon-layer.swift <output.png> <white|red>
import AppKit

let size: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let color = CommandLine.arguments[2] == "red" ? NSColor(srgbRed: 1, green: 0.27, blue: 0.23, alpha: 1) : NSColor.white
let config = NSImage.SymbolConfiguration(pointSize: 480, weight: .semibold).applying(.init(paletteColors: [color]))
let symbol = NSImage(systemSymbolName: "bell.slash.fill", accessibilityDescription: nil)!.withSymbolConfiguration(config)!
let s = symbol.size
symbol.draw(in: NSRect(x: (size - s.width) / 2, y: (size - s.height) / 2, width: s.width, height: s.height))
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
