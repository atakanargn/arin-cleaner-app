import AppKit
import CoreGraphics

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".build/Arin.iconset"
let standaloneLogoPath = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : nil

let fm = FileManager.default
try? fm.removeItem(atPath: outDir)
try fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func renderArinBitmap(size: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
        NSGraphicsContext.restoreGraphicsState()
        return rep
    }
    NSGraphicsContext.current = nsCtx
    let ctx = nsCtx.cgContext
    let s = CGFloat(size)

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    let cs = CGColorSpaceCreateDeviceRGB()
    let margin = s * 0.085
    let rect = CGRect(x: margin, y: margin, width: s - margin * 2, height: s - margin * 2)
    let corner = rect.width * 0.228
    let squircle = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    let center = CGPoint(x: rect.midX, y: rect.midY)

    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // 1. Deep nocturnal obsidian slate base
    let bgColors = [
        CGColor(red: 0.06, green: 0.085, blue: 0.13, alpha: 1.0),
        CGColor(red: 0.032, green: 0.044, blue: 0.075, alpha: 1.0),
        CGColor(red: 0.018, green: 0.025, blue: 0.044, alpha: 1.0)
    ] as CFArray
    if let bg = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
        ctx.drawLinearGradient(bg, start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
    }

    // 2. Ambient Turkuaz + Emerald glow
    let auraColors = [
        CGColor(red: 0.14, green: 0.88, blue: 0.78, alpha: 0.28),
        CGColor(red: 0.18, green: 0.84, blue: 0.56, alpha: 0.10),
        CGColor(red: 0.03, green: 0.05, blue: 0.09, alpha: 0.0)
    ] as CFArray
    if let aura = CGGradient(colorsSpace: cs, colors: auraColors, locations: [0.0, 0.48, 1.0]) {
        ctx.drawRadialGradient(aura, startCenter: center, startRadius: 0, endCenter: center, endRadius: rect.width * 0.48, options: [])
    }

    let ringR = rect.width * 0.31
    let strokeW = max(2.0, rect.width * 0.075)

    // Subtle track ring
    ctx.saveGState()
    ctx.addArc(center: center, radius: ringR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.setLineWidth(strokeW)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
    ctx.strokePath()
    ctx.restoreGState()

    // Primary Turkuaz -> Emerald storage arc
    ctx.saveGState()
    let arc1 = CGMutablePath()
    arc1.addArc(center: center, radius: ringR, startAngle: -.pi * 0.35, endAngle: .pi * 0.82, clockwise: false)
    ctx.addPath(arc1)
    ctx.setLineWidth(strokeW)
    ctx.setLineCap(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    let arc1Colors = [
        CGColor(red: 0.24, green: 0.96, blue: 0.98, alpha: 1.0),
        CGColor(red: 0.16, green: 0.86, blue: 0.56, alpha: 1.0)
    ] as CFArray
    if let g1 = CGGradient(colorsSpace: cs, colors: arc1Colors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(g1, start: CGPoint(x: center.x - ringR, y: center.y + ringR), end: CGPoint(x: center.x + ringR, y: center.y - ringR), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    ctx.restoreGState()

    // Secondary Gold reclaimable arc
    ctx.saveGState()
    let arc2 = CGMutablePath()
    arc2.addArc(center: center, radius: ringR, startAngle: .pi * 0.98, endAngle: .pi * 1.48, clockwise: false)
    ctx.addPath(arc2)
    ctx.setLineWidth(strokeW)
    ctx.setLineCap(.round)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    let arc2Colors = [
        CGColor(red: 1.0, green: 0.90, blue: 0.56, alpha: 1.0),
        CGColor(red: 0.92, green: 0.62, blue: 0.20, alpha: 1.0)
    ] as CFArray
    if let g2 = CGGradient(colorsSpace: cs, colors: arc2Colors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(g2, start: CGPoint(x: center.x - ringR, y: center.y), end: CGPoint(x: center.x, y: center.y - ringR), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    ctx.restoreGState()

    // Center concave 4-point purifying spark
    let sparkR = rect.width * 0.175
    let cOff = sparkR * 0.13
    let spark = CGMutablePath()
    spark.move(to: CGPoint(x: center.x, y: center.y + sparkR))
    spark.addQuadCurve(to: CGPoint(x: center.x + sparkR, y: center.y), control: CGPoint(x: center.x + cOff, y: center.y + cOff))
    spark.addQuadCurve(to: CGPoint(x: center.x, y: center.y - sparkR), control: CGPoint(x: center.x + cOff, y: center.y - cOff))
    spark.addQuadCurve(to: CGPoint(x: center.x - sparkR, y: center.y), control: CGPoint(x: center.x - cOff, y: center.y - cOff))
    spark.addQuadCurve(to: CGPoint(x: center.x, y: center.y + sparkR), control: CGPoint(x: center.x - cOff, y: center.y + cOff))
    spark.closeSubpath()

    ctx.saveGState()
    ctx.addPath(spark)
    ctx.clip()
    let sparkColors = [
        CGColor(red: 1.0, green: 1.0, blue: 0.98, alpha: 1.0),
        CGColor(red: 0.68, green: 0.98, blue: 0.92, alpha: 1.0)
    ] as CFArray
    if let sg = CGGradient(colorsSpace: cs, colors: sparkColors, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(sg, startCenter: center, startRadius: 0, endCenter: center, endRadius: sparkR, options: [])
    }
    ctx.restoreGState()

    // Glass rim highlight
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.setLineWidth(max(1.0, s * 0.011))
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    let rimColors = [
        CGColor(red: 0.35, green: 0.96, blue: 0.94, alpha: 0.28),
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.06),
        CGColor(red: 0.96, green: 0.78, blue: 0.36, alpha: 0.22)
    ] as CFArray
    if let rim = CGGradient(colorsSpace: cs, colors: rimColors, locations: [0.0, 0.5, 1.0]) {
        ctx.drawLinearGradient(rim, start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
    }
    ctx.restoreGState()

    ctx.restoreGState()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func savePNG(_ rep: NSBitmapImageRep, to path: String) throws {
    guard let png = rep.representation(using: .png, properties: [:]) else { return }
    let url = URL(fileURLWithPath: path)
    try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try png.write(to: url)
}

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    // The 512 pt sizes would quadruple the icon; macOS scales this one up in large previews.
    ("icon_256x256@2x.png", 512)
]

for (filename, px) in specs {
    try savePNG(renderArinBitmap(size: px), to: "\(outDir)/\(filename)")
}

if let logoPath = standaloneLogoPath {
    try savePNG(renderArinBitmap(size: 512), to: logoPath)
}
print("Generated Arin iconset at \(outDir)")
