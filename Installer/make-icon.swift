// Draws the installer's app icon into an .iconset folder for iconutil: the "VI" menu bar box on a light tile.
import AppKit

let dir = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
let light = NSColor(srgbRed: 0.957, green: 0.953, blue: 0.941, alpha: 1), dark = NSColor(srgbRed: 0.11, green: 0.114, blue: 0.106, alpha: 1)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let size = points * scale, s = CGFloat(size) / 1024
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                   bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let context = NSGraphicsContext.current!.cgContext
        light.setFill()
        NSBezierPath(roundedRect: NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s), xRadius: 185 * s, yRadius: 185 * s).fill()
        dark.setFill()
        NSBezierPath(roundedRect: NSRect(x: 232 * s, y: 307 * s, width: 560 * s, height: 410 * s), xRadius: 92 * s, yRadius: 92 * s).fill()
        let text = NSAttributedString(string: "VI", attributes: [.font: NSFont.systemFont(ofSize: 300 * s, weight: .semibold), .foregroundColor: light])
        let line = CTLineCreateWithAttributedString(text), box = CTLineGetImageBounds(line, context)
        context.textPosition = CGPoint(x: 512 * s - box.midX, y: 512 * s - box.midY)
        CTLineDraw(line, context)
        NSGraphicsContext.current = nil
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(dir)/\(name)"))
    }
}
