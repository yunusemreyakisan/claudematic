// Draws the app icon: swift tools/icon.swift <output.iconset> [contact-sheet.png]
import AppKit
import SwiftUI

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func bitmap(_ width: Int, _ height: Int, _ draw: (CGContext) -> Void) -> NSBitmapImageRep {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    draw(context)
    return NSBitmapImageRep(cgImage: context.makeImage()!)
}

/// A bar that runs outwards from the center, wider at its outer end.
func ray(angle: CGFloat, from inner: CGFloat, to outer: CGFloat, innerWidth: CGFloat, outerWidth: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: inner, y: -innerWidth / 2))
    path.addLine(to: CGPoint(x: outer, y: -outerWidth / 2))
    path.addArc(center: CGPoint(x: outer, y: 0), radius: outerWidth / 2, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
    path.addLine(to: CGPoint(x: inner, y: innerWidth / 2))
    path.addArc(center: CGPoint(x: inner, y: 0), radius: innerWidth / 2, startAngle: .pi / 2, endAngle: .pi * 1.5, clockwise: false)
    path.closeSubpath()
    var turn = CGAffineTransform(rotationAngle: angle)
    return path.copy(using: &turn)!
}

func drawIcon(_ c: CGContext, size: CGFloat) {
    c.scaleBy(x: size / 1024, y: size / 1024)
    let plate = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = RoundedRectangle(cornerRadius: 185, style: .continuous).path(in: plate).cgPath

    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10 * size / 1024), blur: 22 * size / 1024, color: color(0x000000, 0.3))
    c.addPath(shape); c.setFillColor(color(0xC9603F)); c.fillPath()
    c.restoreGState()

    c.saveGState()
    c.addPath(shape); c.clip()
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [color(0xEE9A72), color(0xBE5030)] as CFArray, locations: [0, 1])!,
                         start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    c.restoreGState()

    // The dial: 11 rays over 270 degrees, lit on one side of the needle.
    c.translateBy(x: 512, y: 478)
    let count = 11, lit = 8
    let angle = { (i: CGFloat) in (225 - 270 * i / CGFloat(count - 1)) * .pi / 180 }
    for i in 0..<count {
        c.addPath(ray(angle: angle(CGFloat(i)), from: 200, to: 304, innerWidth: 40, outerWidth: 62))
        c.setFillColor(i < lit ? color(0xFFF5EA) : color(0x7A2A14, 0.45))
        c.fillPath()
    }
    c.setFillColor(color(0x3A1A10))
    c.addPath(ray(angle: angle(CGFloat(lit) - 0.5), from: 0, to: 262, innerWidth: 74, outerWidth: 22)); c.fillPath()
    c.fillEllipse(in: CGRect(x: -66, y: -66, width: 132, height: 132))
    c.setFillColor(color(0xFFF5EA))
    c.fillEllipse(in: CGRect(x: -27, y: -27, width: 54, height: 54))
}

let folder = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
// No 16 or 32 point files: macOS does not recognize the plate's shape at those sizes and
// puts a gray box around it. Without them it scales a larger one down.
for points in [128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        let image = bitmap(pixels, pixels) { drawIcon($0, size: CGFloat(pixels)) }
        try image.representation(using: .png, properties: [:])!.write(to: folder.appending(path: name))
    }
}
if CommandLine.arguments.count > 2 {
    let sheet = bitmap(1000, 560) { c in
        c.setFillColor(color(0xF2F2F2)); c.fill(CGRect(x: 0, y: 0, width: 560, height: 560))
        c.setFillColor(color(0x1E1E1E)); c.fill(CGRect(x: 560, y: 0, width: 440, height: 560))
        for (x, y, size) in [(24, 24, 512), (590, 280, 256), (880, 350, 64), (880, 290, 32), (930, 290, 16)] as [(CGFloat, CGFloat, CGFloat)] {
            c.saveGState(); c.translateBy(x: x, y: y); drawIcon(c, size: size); c.restoreGState()
        }
    }
    try sheet.representation(using: .png, properties: [:])!.write(to: URL(filePath: CommandLine.arguments[2]))
}
