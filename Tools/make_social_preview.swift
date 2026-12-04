import AppKit
// usage: make_social_preview <icon.svg> <screenshot.png> <out.png>   (1280x640, GitHub social preview size)
let args = CommandLine.arguments
guard args.count == 4, let icon = NSImage(contentsOf: URL(fileURLWithPath: args[1])),
      let shot = NSImage(contentsOf: URL(fileURLWithPath: args[2])) else { print("cannot load inputs"); exit(1) }
let width = 1280, height = 640
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: width, height: height)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let canvas = NSRect(x: 0, y: 0, width: width, height: height)
NSGradient(colors: [NSColor(srgbRed: 0.04, green: 0.08, blue: 0.15, alpha: 1),
                    NSColor(srgbRed: 0.10, green: 0.18, blue: 0.30, alpha: 1)])?.draw(in: canvas, angle: 330)

icon.draw(in: NSRect(x: 64, y: 400, width: 170, height: 170), from: .zero, operation: .sourceOver, fraction: 1)
let title: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 92, weight: .bold), .foregroundColor: NSColor.white]
NSAttributedString(string: "Tickbar", attributes: title).draw(at: NSPoint(x: 76, y: 292))
let paragraph = NSMutableParagraphStyle()
paragraph.lineSpacing = 6
let tagline: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 33, weight: .regular),
    .foregroundColor: NSColor(srgbRed: 0.80, green: 0.87, blue: 0.96, alpha: 1),
    .paragraphStyle: paragraph,
]
NSAttributedString(string: "Live gold, silver, crypto and\nstock prices in your Mac menu bar.\nStreamed, no API key.", attributes: tagline)
    .draw(in: NSRect(x: 76, y: 110, width: 560, height: 170))

let shotHeight: CGFloat = 520
let shotWidth = shot.size.width * shotHeight / shot.size.height
let shotRect = NSRect(x: CGFloat(width) - shotWidth - 64, y: 60, width: shotWidth, height: shotHeight)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
shadow.shadowBlurRadius = 30
shadow.shadowOffset = NSSize(width: 0, height: -10)
shadow.set()
NSColor.black.setFill()
NSBezierPath(roundedRect: shotRect, xRadius: 22, yRadius: 22).fill()
NSGraphicsContext.restoreGraphicsState()
NSGraphicsContext.saveGraphicsState()
NSBezierPath(roundedRect: shotRect, xRadius: 22, yRadius: 22).addClip()
shot.draw(in: shotRect, from: .zero, operation: .sourceOver, fraction: 1)
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[3]))
print("wrote \(args[3])")
