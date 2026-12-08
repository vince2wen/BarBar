#!/usr/bin/env swift
import AppKit
import Foundation

let fm = FileManager.default
let root = URL(fileURLWithPath: fm.currentDirectoryPath)
let outIcns = root.appendingPathComponent("Resources/AppIcon.icns")
let iconset = root.appendingPathComponent(".build/AppIcon.iconset")

try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)
try fm.createDirectory(at: outIcns.deletingLastPathComponent(), withIntermediateDirectories: true)

func renderIcon(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    ctx.imageInterpolation = .high

    let s = CGFloat(pixels)
    let cg = ctx.cgContext

    // Clear canvas
    cg.clear(CGRect(x: 0, y: 0, width: s, height: s))

    // macOS HIG optical inset (~9.7% margin around squircle)
    let inset = s * 0.098
    let box = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = box.width * 0.225
    let squircle = NSBezierPath(roundedRect: box, xRadius: radius, yRadius: radius)

    // Subtle grounded shadow
    cg.saveGState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedRed: 0.04, green: 0.14, blue: 0.36, alpha: 0.32)
    shadow.shadowOffset = NSSize(width: 0, height: -s * 0.018)
    shadow.shadowBlurRadius = s * 0.036
    shadow.set()
    NSColor(calibratedRed: 0.16, green: 0.45, blue: 0.92, alpha: 1).setFill()
    squircle.fill()
    cg.restoreGState()

    // Gradient fill (#3A95FF -> #195CD9)
    cg.saveGState()
    squircle.addClip()
    let grad = NSGradient(colors: [
        NSColor(calibratedRed: 0.24, green: 0.60, blue: 1.00, alpha: 1.0),
        NSColor(calibratedRed: 0.10, green: 0.36, blue: 0.85, alpha: 1.0),
    ])!
    grad.draw(in: box, angle: -90)

    // Soft specular top sheen
    let sheen = NSGradient(colors: [
        NSColor(calibratedWhite: 1.0, alpha: 0.22),
        NSColor(calibratedWhite: 1.0, alpha: 0.0),
    ])!
    sheen.draw(
        in: CGRect(x: box.minX, y: box.minY + box.height * 0.56, width: box.width, height: box.height * 0.44),
        angle: -90
    )

    // Inner hairline highlight
    let strokeRect = box.insetBy(dx: max(0.5, s * 0.004), dy: max(0.5, s * 0.004))
    let strokePath = NSBezierPath(roundedRect: strokeRect, xRadius: radius * 0.98, yRadius: radius * 0.98)
    strokePath.lineWidth = max(1.0, s * 0.008)
    NSColor(calibratedWhite: 1.0, alpha: 0.24).setStroke()
    strokePath.stroke()

    // Three stacked BarBar window cards (AppKit coordinates: y grows upward)
    let cards: [(yFrac: CGFloat, wFrac: CGFloat, hFrac: CGFloat, rFrac: CGFloat, alpha: CGFloat)] = [
        (0.615, 0.50, 0.125, 0.044, 0.54),
        (0.425, 0.60, 0.155, 0.052, 0.82),
        (0.200, 0.70, 0.190, 0.062, 1.00),
    ]

    for card in cards {
        let cw = box.width * card.wFrac
        let ch = box.height * card.hFrac
        let cx = box.midX - cw * 0.5
        let cy = box.minY + box.height * card.yFrac
        let cr = box.width * card.rFrac
        let cardPath = NSBezierPath(roundedRect: CGRect(x: cx, y: cy, width: cw, height: ch), xRadius: cr, yRadius: cr)

        cg.saveGState()
        let cShadow = NSShadow()
        cShadow.shadowColor = NSColor(calibratedRed: 0.04, green: 0.15, blue: 0.42, alpha: 0.22 * card.alpha)
        cShadow.shadowOffset = NSSize(width: 0, height: -s * 0.008)
        cShadow.shadowBlurRadius = s * 0.016
        cShadow.set()
        NSColor(calibratedWhite: 1.0, alpha: card.alpha).setFill()
        cardPath.fill()
        cg.restoreGState()
    }

    cg.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    return rep.representation(using: .png, properties: [:])!
}

let entries: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in entries {
    let data = renderIcon(pixels: px)
    try data.write(to: iconset.appendingPathComponent(name))
}

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconset.path, "-o", outIcns.path]
try proc.run()
proc.waitUntilExit()
guard proc.terminationStatus == 0 else {
    fputs("iconutil failed with status \(proc.terminationStatus)\n", stderr)
    exit(1)
}
print("Generated \(outIcns.path)")
