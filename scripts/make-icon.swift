// Draws the app icon with CoreGraphics and writes Resources/AppIcon.icns.
// Run from the repo root: swift scripts/make-icon.swift
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Draws the icon on a 1024×1024 canvas; `scale` shrinks it for smaller sizes.
func drawIcon(size: Int) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    let scale = CGFloat(size) / 1024
    ctx.scaleBy(x: scale, y: scale)

    // macOS icon grid: an 824×824 rounded square centered on the 1024 canvas.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

    // Night sky gradient (CoreGraphics' y axis points up: first color is the bottom).
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    let sky = CGGradient(
        colorsSpace: space,
        colors: [
            CGColor(srgbRed: 0.03, green: 0.04, blue: 0.12, alpha: 1),
            CGColor(srgbRed: 0.10, green: 0.12, blue: 0.32, alpha: 1),
        ] as CFArray,
        locations: [0, 1]
    )!
    ctx.drawLinearGradient(sky, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])

    // Stars.
    let stars: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [
        (290, 720, 9), (360, 600, 5), (245, 470, 6), (700, 300, 7), (610, 230, 4), (780, 420, 5),
    ]
    ctx.setFillColor(CGColor(srgbRed: 0.95, green: 0.93, blue: 0.80, alpha: 0.85))
    for star in stars {
        ctx.fillEllipse(in: CGRect(x: star.x - star.r, y: star.y - star.r, width: star.r * 2, height: star.r * 2))
    }

    // Crescent moon: a disc minus an offset disc, so the glow follows the crescent only.
    let moon = CGRect(x: 330, y: 300, width: 420, height: 420)
    let bite = moon.offsetBy(dx: -140, dy: 95)
    let crescent = CGPath(ellipseIn: moon, transform: nil)
        .subtracting(CGPath(ellipseIn: bite, transform: nil))
    ctx.setShadow(offset: .zero, blur: 70, color: CGColor(srgbRed: 1, green: 0.92, blue: 0.6, alpha: 0.5))
    ctx.setFillColor(CGColor(srgbRed: 0.98, green: 0.94, blue: 0.78, alpha: 1))
    ctx.addPath(crescent)
    ctx.fillPath()
    ctx.restoreGState()

    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

let iconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

// Every size macOS expects in an .icns, at 1x and 2x.
for base in [16, 32, 128, 256, 512] {
    writePNG(drawIcon(size: base), to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    writePNG(drawIcon(size: base * 2), to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"]
try! iconutil.run()
iconutil.waitUntilExit()
print(iconutil.terminationStatus == 0 ? "Wrote Resources/AppIcon.icns" : "iconutil failed")
