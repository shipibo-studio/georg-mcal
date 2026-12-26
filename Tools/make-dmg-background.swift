// Draws the background image for the disk image window.
//
// Usage: swift Tools/make-dmg-background.swift <out.png>
//
// Rendered at 2x and tagged 144 dpi, so Finder lays it out at 660 x 400 points and
// it stays crisp on a Retina display.

import AppKit

let width: CGFloat = 660
let height: CGFloat = 400
let scale: CGFloat = 2

// Matches the icon artwork.
let brand = NSColor(srgbRed: 0xF2 / 255, green: 0x39 / 255, blue: 0x09 / 255, alpha: 1)
let paper = NSColor(srgbRed: 1.0, green: 0.969, blue: 0.957, alpha: 1)
let ink = NSColor(srgbRed: 0.54, green: 0.48, blue: 0.46, alpha: 1)

// The two icon slots the install script positions items into.
let leftSlot = CGPoint(x: 165, y: 195)
let rightSlot = CGPoint(x: 495, y: 195)

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-dmg-background.swift <out.png>\n".utf8))
    exit(2)
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
    bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0
) else { exit(1) }
rep.size = NSSize(width: width, height: height)

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
// No manual scaling here: the rep's size is 660 x 400 while its bitmap is twice
// that, so the context already maps points to pixels at 2x.
NSGraphicsContext.current!.cgContext.setAllowsAntialiasing(true)
NSGraphicsContext.current!.imageInterpolation = .high

/// AppKit draws from the bottom left; every measurement here is top-down.
func flipped(_ y: CGFloat) -> CGFloat { height - y }

paper.setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()

// An arrow between the two slots, pointing at the Applications folder.
let arrowY = flipped(leftSlot.y)
let arrow = NSBezierPath()
arrow.move(to: CGPoint(x: 296, y: arrowY))
arrow.line(to: CGPoint(x: 352, y: arrowY))
arrow.lineWidth = 6
arrow.lineCapStyle = .round
brand.withAlphaComponent(0.34).setStroke()
arrow.stroke()

let head = NSBezierPath()
head.move(to: CGPoint(x: 340, y: arrowY + 13))
head.line(to: CGPoint(x: 356, y: arrowY))
head.line(to: CGPoint(x: 340, y: arrowY - 13))
head.lineWidth = 6
head.lineCapStyle = .round
head.lineJoinStyle = .round
brand.withAlphaComponent(0.34).setStroke()
head.stroke()

// One line of instruction, low enough not to crowd the icons.
let caption = "Drag Georg mcal to your Applications folder"
let style = NSMutableParagraphStyle()
style.alignment = .center
let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 13, weight: .regular),
    .foregroundColor: ink,
    .paragraphStyle: style,
]
let captionSize = (caption as NSString).size(withAttributes: attributes)
(caption as NSString).draw(
    in: NSRect(x: 0, y: flipped(318) - captionSize.height,
               width: width, height: captionSize.height + 4),
    withAttributes: attributes
)

NSGraphicsContext.restoreGraphicsState()

guard var data = rep.representation(using: .png, properties: [:]) else { exit(1) }
try data.write(to: output)

// Tag the file so Finder renders it at half size instead of filling the window.
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
process.arguments = ["-s", "dpiWidth", "144", "-s", "dpiHeight", "144", output.path]
process.standardOutput = FileHandle.nullDevice
process.standardError = FileHandle.nullDevice
try process.run()
process.waitUntilExit()

data = Data()
print("wrote \(output.lastPathComponent) at \(Int(width * scale))x\(Int(height * scale)) (144 dpi)")
