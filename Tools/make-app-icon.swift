// Renders the source logo into a macOS app icon set.
//
// Usage: swift Tools/make-app-icon.swift <logo.svg> <AppIcon.appiconset>
//
// The logo is a full-bleed square. macOS app icons are not: they sit inside a
// rounded square with transparent margins, so a full-bleed drawing looks like a
// sticker in the Dock next to everything else. This applies Apple's icon grid.

import AppKit
import SwiftUI

// Apple's macOS icon grid (Big Sur and later): on a 1024 pt canvas the body is
// 824 pt wide, centered, with a 185.4 pt corner radius. Both scale with the size.
let bodyRatio: CGFloat = 824.0 / 1024.0
let cornerRatio: CGFloat = 185.4 / 824.0

/// Every pixel size the set needs, derived from the entries below.
let entries: [(size: Int, scale: Int)] = [
    (16, 1), (16, 2),
    (32, 1), (32, 2),
    (128, 1), (128, 2),
    (256, 1), (256, 2),
    (512, 1), (512, 2),
]

guard CommandLine.arguments.count == 3 else {
    FileHandle.standardError.write(Data("usage: make-app-icon.swift <logo.svg> <AppIcon.appiconset>\n".utf8))
    exit(2)
}
let source = URL(fileURLWithPath: CommandLine.arguments[1])
let destination = URL(fileURLWithPath: CommandLine.arguments[2])

guard let logo = NSImage(contentsOf: source) else {
    FileHandle.standardError.write(Data("could not read \(source.path)\n".utf8))
    exit(1)
}

/// Draws the logo clipped to the icon body at one pixel size.
func render(pixels: Int) -> Data? {
    let side = CGFloat(pixels)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }
    rep.size = NSSize(width: side, height: side)

    guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high

    let body = (side * bodyRatio).rounded()
    let inset = ((side - body) / 2).rounded()
    let rect = NSRect(x: inset, y: inset, width: body, height: body)

    // A continuous corner, not a circular one: that is the curve macOS icons use.
    let shape = Path(roundedRect: rect, cornerRadius: body * cornerRatio, style: .continuous)
    context.cgContext.addPath(shape.cgPath)
    context.cgContext.clip()

    logo.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

try? FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)

var images: [[String: String]] = []

// Three pixel sizes are shared by two entries each (32, 256 and 512 are the @1x of
// one row and the @2x of the row below). Render each size once, but always write
// every file: skipping a write would leave a stale file from an earlier run behind,
// and the set would silently mix two pieces of artwork.
var rendered: [Int: Data] = [:]

for entry in entries {
    let pixels = entry.size * entry.scale
    let name = entry.scale == 1
        ? "icon_\(entry.size)x\(entry.size).png"
        : "icon_\(entry.size)x\(entry.size)@\(entry.scale)x.png"

    let data: Data
    if let cached = rendered[pixels] {
        data = cached
    } else {
        guard let fresh = render(pixels: pixels) else {
            FileHandle.standardError.write(Data("failed to render \(pixels)px\n".utf8))
            exit(1)
        }
        rendered[pixels] = fresh
        data = fresh
    }

    try data.write(to: destination.appendingPathComponent(name))
    print("  \(name)  \(pixels)x\(pixels)")

    images.append([
        "idiom": "mac",
        "size": "\(entry.size)x\(entry.size)",
        "scale": "\(entry.scale)x",
        "filename": name,
    ])
}

let contents: [String: Any] = [
    "images": images,
    "info": ["version": 1, "author": "make-app-icon.swift"],
]
let json = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
try json.write(to: destination.appendingPathComponent("Contents.json"))

print("wrote \(images.count) entries to \(destination.lastPathComponent)")
