//
//  HiddifyLogo.swift
//  HiddifyWidget
//
//  The Hiddify mark as a shape, from assets/images/logo.svg, as the app's connect button draws it, so the widget needs no image.
//

import SwiftUI

struct HiddifyLogo: View {
    var style: AnyShapeStyle = AnyShapeStyle(Palette.brand)

    var body: some View {
        ZStack {
            ForEach(0..<LogoPart.parts.count, id: \.self) { index in
                LogoPart(index: index).fill(style, style: FillStyle(eoFill: LogoPart.parts[index].evenOdd))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        // a mark, not text: never mirrored in a right-to-left language
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

private struct LogoPart: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        Self.parts[index].draw(&path) { x, y in
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        return path
    }

    static let parts: [(evenOdd: Bool, draw: (inout Path, (CGFloat, CGFloat) -> CGPoint) -> Void)] = [
        (false, { path, p in
            path.move(to: p(0.73685, 0.20513))
            path.addCurve(to: p(0.74962, 0.18257), control1: p(0.73685, 0.19589), control2: p(0.74169, 0.18732))
            path.addLine(to: p(0.96015, 0.05623))
            path.addCurve(to: p(1.00000, 0.07880), control1: p(0.97769, 0.04571), control2: p(1.00000, 0.05834))
            path.addLine(to: p(1.00000, 0.29547))
            path.addCurve(to: p(0.97369, 0.32179), control1: p(1.00000, 0.31001), control2: p(0.98822, 0.32179))
            path.addLine(to: p(0.76316, 0.32179))
            path.addCurve(to: p(0.73685, 0.29547), control1: p(0.74863, 0.32179), control2: p(0.73685, 0.31001))
            path.addLine(to: p(0.73685, 0.20513))
            path.closeSubpath()
        }),
        (true, { path, p in
            path.move(to: p(0.38120, 0.39311))
            path.addCurve(to: p(0.36842, 0.41568), control1: p(0.37327, 0.39787), control2: p(0.36842, 0.40643))
            path.addLine(to: p(0.36842, 0.66394))
            path.addLine(to: p(0.36842, 0.69024))
            path.addLine(to: p(0.36842, 0.69025))
            path.addLine(to: p(0.36842, 0.72969))
            path.addCurve(to: p(0.34210, 0.75469), control1: p(0.36842, 0.74422), control2: p(0.35664, 0.75469))
            path.addLine(to: p(0.28947, 0.75469))
            path.addCurve(to: p(0.26316, 0.72969), control1: p(0.27494, 0.75469), control2: p(0.26316, 0.74422))
            path.addLine(to: p(0.26316, 0.69024))
            path.addLine(to: p(0.26316, 0.52619))
            path.addCurve(to: p(0.22330, 0.50362), control1: p(0.26316, 0.50573), control2: p(0.24084, 0.49310))
            path.addLine(to: p(0.01278, 0.62995))
            path.addCurve(to: p(0.00000, 0.65252), control1: p(0.00485, 0.63471), control2: p(0.00000, 0.64328))
            path.addLine(to: p(0.00000, 0.92710))
            path.addCurve(to: p(0.02632, 0.95341), control1: p(0.00000, 0.94163), control2: p(0.01178, 0.95341))
            path.addLine(to: p(0.23684, 0.95341))
            path.addCurve(to: p(0.26316, 0.92710), control1: p(0.25138, 0.95341), control2: p(0.26316, 0.94163))
            path.addLine(to: p(0.26316, 0.90076))
            path.addLine(to: p(0.26316, 0.86768))
            path.addCurve(to: p(0.28947, 0.84434), control1: p(0.26316, 0.85314), control2: p(0.27494, 0.84434))
            path.addLine(to: p(0.34210, 0.84434))
            path.addCurve(to: p(0.36842, 0.86768), control1: p(0.35664, 0.84434), control2: p(0.36842, 0.85314))
            path.addLine(to: p(0.36842, 0.90076))
            path.addLine(to: p(0.36842, 0.92710))
            path.addCurve(to: p(0.39474, 0.95341), control1: p(0.36842, 0.94163), control2: p(0.38020, 0.95341))
            path.addLine(to: p(0.60526, 0.95341))
            path.addCurve(to: p(0.63158, 0.92710), control1: p(0.61980, 0.95341), control2: p(0.63158, 0.94163))
            path.addLine(to: p(0.63158, 0.69025))
            path.addLine(to: p(0.63158, 0.66394))
            path.addLine(to: p(0.63158, 0.28935))
            path.addCurve(to: p(0.59172, 0.26678), control1: p(0.63158, 0.26889), control2: p(0.60926, 0.25626))
            path.addLine(to: p(0.38120, 0.39311))
            path.closeSubpath()
        }),
        (false, { path, p in
            path.move(to: p(0.73686, 0.42969))
            path.addLine(to: p(0.73686, 0.92969))
            path.addCurve(to: p(0.76318, 0.95469), control1: p(0.73686, 0.94349), control2: p(0.74864, 0.95469))
            path.addLine(to: p(0.97370, 0.95469))
            path.addCurve(to: p(1.00002, 0.92969), control1: p(0.98824, 0.95469), control2: p(1.00002, 0.94349))
            path.addLine(to: p(1.00002, 0.42969))
            path.addCurve(to: p(0.97370, 0.40469), control1: p(1.00002, 0.41588), control2: p(0.98824, 0.40469))
            path.addLine(to: p(0.76318, 0.40469))
            path.addCurve(to: p(0.73686, 0.42969), control1: p(0.74864, 0.40469), control2: p(0.73686, 0.41588))
            path.closeSubpath()
        }),
    ]
}
