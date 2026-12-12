// Renders the full-bleed 1024×1024 master artwork for the Virtual Translator app icon.
// build_app.sh clips this master into the macOS squircle, so the art here is a plain square.
//
// Usage: swift Scripts/render_app_icon.swift Resources/AppIconMaster.png
import AppKit
import CoreGraphics

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIconMaster.png"
let size = 1024

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

let bgTop = rgb(0x13364A)
let bgBottom = rgb(0x030D19)

guard let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("Cannot create bitmap context") }

// Work in the same 100×100, y-down space as the SVG design.
ctx.translateBy(x: 0, y: CGFloat(size))
ctx.scaleBy(x: CGFloat(size) / 100, y: -CGFloat(size) / 100)

// Background gradient (top → bottom)
let gradient = CGGradient(colorsSpace: nil, colors: [bgTop, bgBottom] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 50, y: 0), end: CGPoint(x: 50, y: 100), options: [])

func fill(_ points: [CGPoint], _ color: CGColor) {
    ctx.beginPath()
    ctx.addLines(between: points)
    ctx.closePath()
    ctx.setFillColor(color)
    ctx.fillPath()
}

ctx.setShadow(offset: .zero, blur: 55, color: rgb(0x21EDFF, 0.55))
fill([CGPoint(x: 12, y: 21), CGPoint(x: 27, y: 21), CGPoint(x: 49, y: 65),
      CGPoint(x: 72, y: 21), CGPoint(x: 88, y: 21), CGPoint(x: 57, y: 81),
      CGPoint(x: 41, y: 81)], rgb(0x5CF4FF))
fill([CGPoint(x: 34, y: 21), CGPoint(x: 65, y: 21), CGPoint(x: 59, y: 33),
      CGPoint(x: 53, y: 33), CGPoint(x: 46, y: 46)], rgb(0x5B9BFF))

guard let image = ctx.makeImage() else { fatalError("Cannot render image") }
let rep = NSBitmapImageRep(cgImage: image)
guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("Cannot encode PNG") }
try png.write(to: URL(fileURLWithPath: outputPath))
print("Wrote \(outputPath)")
