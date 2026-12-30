#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Renders upgraded Light, Dark, and Tinted 1024x1024 iOS icons + all macOS AppIcon sizes
// for Lexicon Lengthen (open editorial dictionary + lengthening syllable cadence bars + voice narration arcs).

struct Palette {
    let bgTop: NSColor
    let bgBottom: NSColor
    let radialGlow: NSColor
    let coverFill: NSColor
    let pageFill: NSColor
    let pageStroke: NSColor
    let spineColor: NSColor
    let bookmarkColor: NSColor
    let barColors: [NSColor]
    let waveColor: NSColor
    let shadow: NSColor
}

func hex(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> NSColor {
    NSColor(srgbRed: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
}

let lightPalette = Palette(
    bgTop: hex(76, 74, 194),           // Lexicon Lengthen royal indigo (0.30, 0.29, 0.76)
    bgBottom: hex(34, 36, 98),         // deep dictionary navy-indigo
    radialGlow: hex(238, 178, 86, 0.24),
    coverFill: hex(24, 28, 72),
    pageFill: hex(252, 249, 242),      // crisp warm book paper
    pageStroke: hex(44, 48, 108),
    spineColor: hex(216, 206, 186),
    bookmarkColor: hex(236, 162, 58),  // warm dictionary ribbon gold
    barColors: [
        hex(76, 74, 194),
        hex(56, 146, 224),
        hex(236, 152, 54),
    ],
    waveColor: hex(248, 202, 110),
    shadow: hex(12, 14, 42, 0.34)
)

let darkPalette = Palette(
    bgTop: hex(26, 27, 68),
    bgBottom: hex(12, 13, 34),
    radialGlow: hex(120, 118, 245, 0.22),
    coverFill: hex(18, 20, 48),
    pageFill: hex(38, 42, 86),
    pageStroke: hex(196, 200, 244),
    spineColor: hex(72, 78, 134),
    bookmarkColor: hex(246, 176, 68),
    barColors: [
        hex(142, 146, 255),
        hex(94, 188, 255),
        hex(248, 178, 74),
    ],
    waveColor: hex(248, 202, 110),
    shadow: hex(0, 0, 0, 0.50)
)

let tintedPalette = Palette(
    bgTop: hex(34, 34, 36),
    bgBottom: hex(16, 16, 18),
    radialGlow: hex(255, 255, 255, 0.10),
    coverFill: hex(255, 255, 255, 0.12),
    pageFill: hex(255, 255, 255, 0.20),
    pageStroke: hex(255, 255, 255),
    spineColor: hex(255, 255, 255, 0.45),
    bookmarkColor: hex(255, 255, 255),
    barColors: [
        hex(255, 255, 255, 0.72),
        hex(255, 255, 255, 0.86),
        hex(255, 255, 255),
    ],
    waveColor: hex(255, 255, 255, 0.90),
    shadow: hex(0, 0, 0, 0.30)
)

func renderIconImage(palette: Palette, pixelSize: Int) -> CGImage {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    let s = CGFloat(pixelSize) / 1024.0
    ctx.scaleBy(x: s, y: s)

    // 1. Full-bleed rich royal indigo gradient (drawsBeforeStartLocation + drawsAfterEndLocation fills corners!)
    if let grad = CGGradient(colorsSpace: cs, colors: [palette.bgTop.cgColor, palette.bgBottom.cgColor] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(
            grad,
            start: CGPoint(x: 240, y: 1024),
            end: CGPoint(x: 784, y: 0),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }
    if let rad = CGGradient(colorsSpace: cs, colors: [palette.radialGlow.cgColor, hex(0, 0, 0, 0).cgColor] as CFArray, locations: [0, 1]) {
        ctx.drawRadialGradient(rad, startCenter: CGPoint(x: 512, y: 740), startRadius: 20, endCenter: CGPoint(x: 512, y: 740), endRadius: 500, options: [])
    }

    // 2. Spoken-word audio waveform crest above the open lexicon book (phoneme & voice narration)
    let waveBars: [(CGFloat, CGFloat)] = [
        (-180, 44), (-120, 88), (-60, 134), (0, 168), (60, 134), (120, 88), (180, 44)
    ]
    let waveCenterY: CGFloat = 782
    for (dx, barH) in waveBars {
        let bw: CGFloat = 26
        let rect = CGRect(x: 512 + dx - bw * 0.5, y: waveCenterY - barH * 0.5, width: bw, height: barH)
        let pill = CGPath(roundedRect: rect, cornerWidth: bw * 0.5, cornerHeight: bw * 0.5, transform: nil)
        ctx.saveGState()
        let distFactor = 1.0 - abs(dx) / 260.0
        ctx.addPath(pill)
        ctx.setFillColor(palette.waveColor.withAlphaComponent(0.55 + 0.45 * distFactor).cgColor)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // 3. Open Dictionary Book Silhouette (left & right arched pages)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: palette.shadow.cgColor)

    // Back book cover binding
    let coverRect = CGRect(x: 132, y: 186, width: 760, height: 470)
    let coverPath = CGPath(roundedRect: coverRect, cornerWidth: 46, cornerHeight: 46, transform: nil)
    ctx.addPath(coverPath)
    ctx.setFillColor(palette.coverFill.cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    // Left page (gracefully curved top & bottom spine fold)
    let leftPage = CGMutablePath()
    leftPage.move(to: CGPoint(x: 162, y: 222))
    leftPage.addLine(to: CGPoint(x: 162, y: 622))
    leftPage.addQuadCurve(to: CGPoint(x: 500, y: 590), control: CGPoint(x: 340, y: 656))
    leftPage.addLine(to: CGPoint(x: 500, y: 214))
    leftPage.addQuadCurve(to: CGPoint(x: 162, y: 222), control: CGPoint(x: 340, y: 256))
    leftPage.closeSubpath()

    // Right page
    let rightPage = CGMutablePath()
    rightPage.move(to: CGPoint(x: 862, y: 222))
    rightPage.addLine(to: CGPoint(x: 862, y: 622))
    rightPage.addQuadCurve(to: CGPoint(x: 524, y: 590), control: CGPoint(x: 684, y: 656))
    rightPage.addLine(to: CGPoint(x: 524, y: 214))
    rightPage.addQuadCurve(to: CGPoint(x: 862, y: 222), control: CGPoint(x: 684, y: 256))
    rightPage.closeSubpath()

    ctx.saveGState()
    ctx.addPath(leftPage); ctx.setFillColor(palette.pageFill.cgColor); ctx.fillPath()
    ctx.addPath(rightPage); ctx.setFillColor(palette.pageFill.cgColor); ctx.fillPath()
    ctx.addPath(leftPage); ctx.setStrokeColor(palette.pageStroke.cgColor); ctx.setLineWidth(10); ctx.setLineJoin(.round); ctx.strokePath()
    ctx.addPath(rightPage); ctx.setStrokeColor(palette.pageStroke.cgColor); ctx.setLineWidth(10); ctx.setLineJoin(.round); ctx.strokePath()
    ctx.restoreGState()

    // Center golden bookmark ribbon emerging from spine bottom
    ctx.saveGState()
    let ribbon = CGMutablePath()
    ribbon.move(to: CGPoint(x: 484, y: 220))
    ribbon.addLine(to: CGPoint(x: 540, y: 220))
    ribbon.addLine(to: CGPoint(x: 540, y: 120))
    ribbon.addLine(to: CGPoint(x: 512, y: 152))
    ribbon.addLine(to: CGPoint(x: 484, y: 120))
    ribbon.closeSubpath()
    ctx.addPath(ribbon)
    ctx.setFillColor(palette.bookmarkColor.cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    // 4. Lengthening Syllable / Lexicon Bars across the open pages!
    // Three progressive rows showing words lengthening syllable-by-syllable:
    // Row 1 (top): short word (2 syllables on left page)
    // Row 2 (mid): medium word (3 syllables)
    // Row 3 (bot): lengthened word spanning brightly across BOTH pages!
    func drawPill(_ rect: CGRect, color: NSColor) {
        let p = CGPath(roundedRect: rect, cornerWidth: rect.height * 0.5, cornerHeight: rect.height * 0.5, transform: nil)
        ctx.addPath(p)
        ctx.setFillColor(color.cgColor)
        ctx.fillPath()
    }

    let h: CGFloat = 46
    // Row 1 (y = 510): short 2-part word
    drawPill(CGRect(x: 214, y: 500, width: 108, height: h), color: palette.barColors[0])
    drawPill(CGRect(x: 344, y: 500, width: 112, height: h), color: palette.barColors[0].withAlphaComponent(0.65))

    // Row 2 (y = 408): longer 3-part word bridging across the spine
    drawPill(CGRect(x: 214, y: 404, width: 126, height: h), color: palette.barColors[1])
    drawPill(CGRect(x: 360, y: 404, width: 102, height: h), color: palette.barColors[1])
    drawPill(CGRect(x: 562, y: 404, width: 146, height: h), color: palette.barColors[1].withAlphaComponent(0.78))

    // Row 3 (y = 308): full lengthened word spanning both pages in radiant gold with forward arrow chevron!
    drawPill(CGRect(x: 214, y: 308, width: 118, height: h), color: palette.barColors[2])
    drawPill(CGRect(x: 352, y: 308, width: 110, height: h), color: palette.barColors[2])
    drawPill(CGRect(x: 562, y: 308, width: 120, height: h), color: palette.barColors[2])
    drawPill(CGRect(x: 702, y: 308, width: 108, height: h), color: palette.barColors[2])

    // Subtle right-page phonetic dot accents on top row
    drawPill(CGRect(x: 562, y: 500, width: 224, height: h), color: palette.spineColor.withAlphaComponent(0.55))

    return ctx.makeImage()!
}

func savePNG(_ cgImage: CGImage, to url: URL) throws {
    guard let png = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:]) else {
        fatalError("PNG encoding failed")
    }
    try png.write(to: url)
}

let iconDir = URL(fileURLWithPath: "/Users/michaelschwab/1 Projects/Lexicon Lengthen/LexiconLengthen/Lexicon Lengthen/Assets.xcassets/AppIcon.appiconset")

try savePNG(renderIconImage(palette: lightPalette, pixelSize: 1024), to: iconDir.appendingPathComponent("AppIcon-1024.png"))
try savePNG(renderIconImage(palette: darkPalette, pixelSize: 1024), to: iconDir.appendingPathComponent("AppIcon-1024-dark.png"))
try savePNG(renderIconImage(palette: tintedPalette, pixelSize: 1024), to: iconDir.appendingPathComponent("AppIcon-1024-tinted.png"))

// Regenerate every macOS size in place matching existing Contents.json filenames!
let macSizes: [(Int, String)] = [
    (16, "AppIcon-16.png"),
    (32, "AppIcon-16@2x.png"),
    (32, "AppIcon-32.png"),
    (64, "AppIcon-32@2x.png"),
    (128, "AppIcon-128.png"),
    (256, "AppIcon-128@2x.png"),
    (256, "AppIcon-256.png"),
    (512, "AppIcon-256@2x.png"),
    (512, "AppIcon-512.png"),
    (1024, "AppIcon-512@2x.png"),
]
for (px, fname) in macSizes {
    try savePNG(renderIconImage(palette: lightPalette, pixelSize: px), to: iconDir.appendingPathComponent(fname))
}
print("Lexicon Lengthen: wrote iOS Light/Dark/Tinted + all 10 macOS icon sizes")
