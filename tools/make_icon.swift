// Generates the placeholder app icon: the tuner meter motif (ticks, in-tune band, green needle) on Anthracite.
// Usage: swift tools/make_icon.swift App/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat((hex >> 16) & 255) / 255, CGFloat((hex >> 8) & 255) / 255, CGFloat(hex & 255) / 255, alpha])!
}
ctx.setFillColor(color(0x0F0F0F))
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

// 11 ticks across the middle, tallest at centre; in-tune band behind the centre tick.
let left: CGFloat = 150, right: CGFloat = 874, baseY: CGFloat = 242
ctx.setFillColor(color(0x007A5E, 0.30))
ctx.addPath(CGPath(roundedRect: CGRect(x: 512 - 60, y: baseY - 20, width: 120, height: 400), cornerWidth: 24, cornerHeight: 24, transform: nil))
ctx.fillPath()
for i in 0...10 {
    let x = left + (right - left) * CGFloat(i) / 10
    let h: CGFloat = i == 5 ? 300 : (i == 0 || i == 10 || i == 2 || i == 8) ? 200 : 130
    ctx.setFillColor(color(i == 5 ? 0xFDFCFD : 0x8F857B))
    ctx.addPath(CGPath(roundedRect: CGRect(x: x - 11, y: baseY, width: 22, height: h), cornerWidth: 11, cornerHeight: 11, transform: nil))
    ctx.fillPath()
}
// Needle just right of centre, tall, with a round head.
let needleX: CGFloat = 512
ctx.setFillColor(color(0x00B386))
ctx.addPath(CGPath(roundedRect: CGRect(x: needleX - 20, y: baseY - 20, width: 40, height: 520), cornerWidth: 20, cornerHeight: 20, transform: nil))
ctx.fillPath()
ctx.fillEllipse(in: CGRect(x: needleX - 70, y: baseY + 400, width: 140, height: 140))

let url = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
