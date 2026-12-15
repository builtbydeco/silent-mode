// Draws the picture behind the disk image window: a quiet silver ground with
// an arrow from the app to the Applications folder.
// Usage: swift tools/make-dmg-background.swift <output.png> <scale>
import AppKit

let scale = CGFloat(Double(CommandLine.arguments[2]) ?? 1)
let w: CGFloat = 600, h: CGFloat = 380
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w * scale), pixelsHigh: Int(h * scale),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: w, height: h)
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

NSColor(srgbRed: 0.918, green: 0.918, blue: 0.906, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: w, height: h).fill()

// Icons sit at x 160 and 440, 170 from the top (AppKit counts from the bottom).
let y = h - 170
let ink = NSColor(srgbRed: 0.09, green: 0.09, blue: 0.10, alpha: 1)
let arrow = NSBezierPath()
arrow.move(to: NSPoint(x: 262, y: y))
arrow.line(to: NSPoint(x: 336, y: y))
arrow.move(to: NSPoint(x: 322, y: y + 14))
arrow.line(to: NSPoint(x: 338, y: y))
arrow.line(to: NSPoint(x: 322, y: y - 14))
arrow.lineWidth = 5
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
ink.withAlphaComponent(0.55).setStroke()
arrow.stroke()

let style = NSMutableParagraphStyle()
style.alignment = .center
let title = NSAttributedString(string: "Drag Silent Mode into Applications", attributes: [
    .font: NSFont.systemFont(ofSize: 17, weight: .semibold), .foregroundColor: ink, .paragraphStyle: style])
title.draw(in: NSRect(x: 0, y: h - 66, width: w, height: 24))
let note = NSAttributedString(string: "Then open it once and add it to Control Center.", attributes: [
    .font: NSFont.systemFont(ofSize: 13, weight: .regular), .foregroundColor: ink.withAlphaComponent(0.62), .paragraphStyle: style])
note.draw(in: NSRect(x: 0, y: 44, width: w, height: 20))

NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
