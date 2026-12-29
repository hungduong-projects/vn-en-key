// Draws the menu bar icon into an .iconset folder for iconutil: a filled box with "VI" cut out, like Apple's keyboards.
// macOS draws its own box from TISIconLabels where it can; this file is the fallback.
import AppKit

let dir = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
for (size, name) in [(16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x")] {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.black.setFill()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: s, height: s), xRadius: s * 0.2, yRadius: s * 0.2).fill()
    NSGraphicsContext.current?.compositingOperation = .destinationOut
    let font = NSFont.systemFont(ofSize: s * 0.66, weight: .semibold)
    let text = NSAttributedString(string: "VI", attributes: [.font: font, .foregroundColor: NSColor.black])
    let line = CTLineCreateWithAttributedString(text), box = CTLineGetImageBounds(line, NSGraphicsContext.current!.cgContext)
    let context = NSGraphicsContext.current!.cgContext
    context.textPosition = CGPoint(x: (s - box.width) / 2 - box.minX, y: (s - box.height) / 2 - box.minY)
    CTLineDraw(line, context)
    NSGraphicsContext.current = nil
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(dir)/icon_\(name).png"))
}
