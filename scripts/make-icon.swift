// make-icon.swift - draws the large sizes of the NetBar app icon (64 to 1024 px).
// Usage: swift scripts/make-icon.swift <AppIcon.appiconset folder>
// The 16 and 32 px pictures (icon_16x16, icon_16x16@2x, icon_32x32) are drawn on the pixel
// grid for those sizes and are not made here: never scale a large one down over them.
import AppKit
import SwiftUI

guard CommandLine.arguments.count > 1 else { fatalError("usage: make-icon.swift <appiconset>") }
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat((hex >> 16) & 0xFF) / 255,
            CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, alpha])!
}

// All shapes are written on a 1024 canvas with y going down; the tile is that canvas
// shrunk to 824 and centred, which is the Mac icon grid.
func draw(_ ctx: CGContext) {
    func shape(_ points: [(CGFloat, CGFloat)], _ color: CGColor) {
        ctx.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        ctx.closePath()
        ctx.setFillColor(color)
        ctx.fillPath()
    }
    // Download: the large white arrow. Upload: the small cyan one, raised at the top right.
    shape([(334, 322), (466, 322), (466, 600), (575, 600), (400, 800), (225, 600), (334, 600)], rgb(0xFFFFFF))
    shape([(702.5, 230), (785, 325), (734.5, 325), (734.5, 455), (670.5, 455), (670.5, 325), (620, 325)], rgb(0x25C7E8))
}

for (names, px) in [(["icon_32x32@2x"], 64), (["icon_128x128"], 128),
                    (["icon_128x128@2x", "icon_256x256"], 256),
                    (["icon_256x256@2x", "icon_512x512"], 512), (["icon_512x512@2x"], 1024)] {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let k = CGFloat(px) / 1024
    ctx.scaleBy(x: k, y: k)

    // Ground: flat near black, with the soft shadow Mac icons carry.
    let tile = RoundedRectangle(cornerRadius: 185, style: .continuous)
        .path(in: CGRect(x: 100, y: 100, width: 824, height: 824)).cgPath
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * k), blur: 24 * k, color: rgb(0x000000, 0.3))
    ctx.addPath(tile)
    ctx.setFillColor(rgb(0x18181B))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.translateBy(x: 100, y: 924)
    ctx.scaleBy(x: 824.0 / 1024, y: -824.0 / 1024)
    draw(ctx)

    let png = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    for name in names { try! png.write(to: folder.appendingPathComponent(name + ".png")) }
}
