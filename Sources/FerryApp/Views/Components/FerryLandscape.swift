import FerryCore
import SwiftUI

struct FerryMark: View {
    var size: CGFloat = 23

    var body: some View {
        Canvas { context, bounds in
            context.scaleBy(x: bounds.width / 100, y: bounds.height / 100)
            context.fill(Path(CGRect(x: 0, y: 0, width: 100, height: 100)), with: .linearGradient(
                Gradient(colors: [Color(hex: 0x42D4C5), Color(hex: 0x1095AB)]),
                startPoint: .zero, endPoint: CGPoint(x: 30, y: 100)
            ))
            context.polygon([23, 57, 49, 18, 49, 57], .white)
            context.polygon([53, 57, 53, 31, 72, 57], Color(hex: 0xFF8951))
            context.polygon([23, 62, 77, 62, 67, 71, 33, 71], .white)
            var wave = Path()
            wave.move(to: CGPoint(x: 16, y: 81))
            for x in stride(from: 16, to: 80, by: 16) {
                wave.addQuadCurve(to: CGPoint(x: x + 16, y: 81), control: CGPoint(x: x + 8, y: x % 32 == 0 ? 86 : 76))
            }
            context.stroke(wave, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct SidebarBrand: View {
    @Environment(\.appLanguage) private var language

    var body: some View {
        HStack(spacing: 10) {
            FerryMark(size: 33)
            Text(L10n(language).brandName).font(.system(size: 19, weight: .semibold))
        }
        .padding(.leading, 7)
        .padding(.bottom, 18)
    }
}

private extension GraphicsContext {
    func polygon(_ coordinates: [CGFloat], _ color: Color) {
        var path = Path()
        for i in stride(from: 0, to: coordinates.count, by: 2) {
            let point = CGPoint(x: coordinates[i], y: coordinates[i + 1])
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        fill(path, with: .color(color))
    }
}

/// The same shoreline at every size, with a fixed seed for the ripples.
struct FerryLandscape: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            let dark = scheme == .dark
            let heights: [UInt32] = dark
                ? [0x475F69, 0x365461, 0x294957, 0x203D47, 0x0D2D37]
                : [0xD0DEDC, 0xB4D2D1, 0x92BFBE, 0x63A5A8, 0x357E86]
            context.scaleBy(x: size.width / 300, y: size.height / 220)
            func band(_ start: CGFloat, _ end: CGFloat, _ colors: [Color]) {
                context.fill(Path(CGRect(x: 0, y: start, width: 300, height: end - start)),
                             with: .linearGradient(Gradient(colors: colors),
                                                   startPoint: CGPoint(x: 0, y: start), endPoint: CGPoint(x: 0, y: end)))
            }
            band(0, 145, [Stage.sidebarFill, Color(hex: dark ? 0x1A3039 : 0xE1EEEE), Color(hex: dark ? 0x3B555D : 0xFFF1DB)])
            let width = 26 * size.height * 300 / (220 * size.width)
            context.fill(Path(ellipseIn: CGRect(x: 205 - width / 2, y: 72, width: width, height: 26)),
                         with: .color(Color(hex: dark ? 0xFFE7B0 : 0xFFAD78)))
            band(144, 220, [Color(hex: dark ? 0x36545B : 0xD9ECE7), Color(hex: dark ? 0x0D292E : 0x8AC3C5)])

            var seed: UInt32 = 9
            func random() -> CGFloat {
                seed = seed &* 1664525 &+ 1013904223
                return CGFloat(seed) / CGFloat(UInt32.max)
            }
            func ridge(_ layer: Int, _ points: [(CGFloat, CGFloat)]) {
                guard let first = points.first, let last = points.last else { return }
                var outline: [CGFloat] = [first.0, last.1]
                for ((x, y), (endX, endY)) in zip(points, points.dropFirst()) {
                    for u in stride(from: x, to: endX, by: 1) {
                        let height = y + (endY - y) * (u - x) / (endX - x)
                        outline += [u, height + sin(u / 5) * 1.5 - random() * (layer > 2 ? 6 : 3)]
                    }
                }
                outline += [last.0, last.1]
                context.polygon(outline, Color(hex: heights[layer], opacity: layer < 2 ? 0.63 : 0.96))
            }
            ridge(0, [(0,73),(28,86),(57,76),(100,110),(152,91),(213,120),(289,76),(302,82),(302,144)])
            ridge(1, [(0,95),(38,103),(74,92),(135,126),(194,107),(228,118),(284,96),(302,102),(302,144)])
            ridge(2, [(0,81),(40,97),(81,119),(112,122),(180,145)])
            ridge(2, [(121,149),(176,133),(212,130),(250,110),(277,112),(302,94),(302,149)])
            ridge(3, [(0,106),(41,122),(68,142),(118,153)])
            ridge(4, [(202,159),(258,139),(302,119),(302,159)])
            ridge(4, [(0,134),(23,143),(46,158),(78,165)])
            for _ in 0..<370 {
                let x = random() * 300
                let y = 146 + random() * 74
                let color: Color = abs(x - 205) < random() * 22 ? .orange : (random() < 0.7 ? .white : .teal)
                context.fill(Path(CGRect(x: x, y: y, width: random() * 13, height: 0.9)), with: .color(color.opacity(random() * 0.32)))
            }
            for (x, y) in [(98,62), (114,53), (127,65)] {
                var bird = Path()
                bird.move(to: CGPoint(x: x - 5, y: y))
                bird.addLine(to: CGPoint(x: x, y: y + 3))
                bird.addLine(to: CGPoint(x: x + 5, y: y - 1))
                context.stroke(bird, with: .color(Stage.textSecondary), lineWidth: 1.3)
            }
            band(0, 112, [Stage.sidebarFill, Stage.sidebarFill.opacity(0.8), Stage.sidebarFill.opacity(0)])
            context.polygon([125,178,157,177,151,181,130,181], Color(hex: 0x173E45))
            context.polygon([139,147,138,175,125,175], Color(hex: 0xFFF9E9))
            context.polygon([142,155,153,175,142,175], Color(hex: 0xE98553))
            for index in 0..<17 {
                let color: Color = index < 4 ? .black : (index.isMultiple(of: 2) ? .white : .orange)
                context.fill(Path(CGRect(x: 130 + random() * 13, y: 182 + CGFloat(index), width: random() * 12, height: 0.8)),
                             with: .color(color.opacity(0.42 - Double(index) / 42)))
            }
        }
        .frame(height: 150)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
