import AppKit

enum MenuBarIcon {
    private static let artBox = CGRect(x: 1, y: 6, width: 36, height: 29)

    static func make(height: CGFloat = 15, accessibilityDescription: String) -> NSImage {
        let scale = height / artBox.height
        let size = NSSize(width: (artBox.width * scale).rounded(.up), height: height)

        let image = NSImage(size: size, flipped: true) { rect in
            var transform = AffineTransform(translationByX: -artBox.minX, byY: -artBox.minY)
            transform.append(AffineTransform(scale: scale))
            // Center horizontally if rounding widened the image.
            transform.append(AffineTransform(translationByX: (rect.width - artBox.width * scale) / 2, byY: 0))

            func polygon(_ points: [CGPoint]) -> NSBezierPath {
                let path = NSBezierPath()
                path.move(to: points[0])
                points.dropFirst().forEach { path.line(to: $0) }
                path.close()
                path.transform(using: transform)
                return path
            }

            NSColor.black.setFill()
            polygon([CGPoint(x: 1, y: 6), CGPoint(x: 8, y: 6), CGPoint(x: 18, y: 27),
                     CGPoint(x: 29, y: 6), CGPoint(x: 37, y: 6), CGPoint(x: 22, y: 35),
                     CGPoint(x: 14, y: 35)]).fill()
            polygon([CGPoint(x: 11, y: 6), CGPoint(x: 26, y: 6), CGPoint(x: 23, y: 12),
                     CGPoint(x: 20, y: 12), CGPoint(x: 17, y: 18)]).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = accessibilityDescription
        return image
    }
}
