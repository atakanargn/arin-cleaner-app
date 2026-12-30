import SwiftUI

/// Single-pass vector geometric emblem for Arın (Turkuaz + Emerald/Gold Seljuk-inspired ring & spark).
struct ArinEmblem: View {
    var isScanning: Bool = false
    var size: CGFloat = 36

    var body: some View {
        Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height)
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let bgRect = CGRect(x: 0.5, y: 0.5, width: s - 1, height: s - 1)
            let bgPath = Path(roundedRect: bgRect, cornerRadius: s * 0.26, style: .continuous)

            ctx.fill(
                bgPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.07, green: 0.11, blue: 0.16),
                        Color(red: 0.035, green: 0.05, blue: 0.085)
                    ]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: s, y: s)
                )
            )
            ctx.stroke(bgPath, with: .color(Color.white.opacity(0.16)), lineWidth: 0.8)

            // Outer Turkuaz/Emerald segmented storage arc
            let ringR = s * 0.30
            let ringStroke = max(1.6, s * 0.068)
            var arc1 = Path()
            arc1.addArc(center: center, radius: ringR, startAngle: .degrees(-135), endAngle: .degrees(80), clockwise: false)
            ctx.stroke(
                arc1,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.20, green: 0.94, blue: 0.96),
                        Color(red: 0.16, green: 0.86, blue: 0.56)
                    ]),
                    startPoint: CGPoint(x: center.x - ringR, y: center.y - ringR),
                    endPoint: CGPoint(x: center.x + ringR, y: center.y + ringR)
                ),
                style: StrokeStyle(lineWidth: ringStroke, lineCap: .round)
            )

            // Secondary gilded accent arc (reclaimable gleam)
            var arc2 = Path()
            arc2.addArc(center: center, radius: ringR, startAngle: .degrees(108), endAngle: .degrees(198), clockwise: false)
            ctx.stroke(
                arc2,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 1.0, green: 0.88, blue: 0.52),
                        Color(red: 0.92, green: 0.62, blue: 0.20)
                    ]),
                    startPoint: CGPoint(x: center.x - ringR, y: center.y),
                    endPoint: CGPoint(x: center.x, y: center.y - ringR)
                ),
                style: StrokeStyle(lineWidth: ringStroke, lineCap: .round)
            )

            // Center 4-point purifying spark
            let sparkR = s * (isScanning ? 0.17 : 0.15)
            let cOff = sparkR * 0.14
            var spark = Path()
            spark.move(to: CGPoint(x: center.x, y: center.y - sparkR))
            spark.addQuadCurve(to: CGPoint(x: center.x + sparkR, y: center.y), control: CGPoint(x: center.x + cOff, y: center.y - cOff))
            spark.addQuadCurve(to: CGPoint(x: center.x, y: center.y + sparkR), control: CGPoint(x: center.x + cOff, y: center.y + cOff))
            spark.addQuadCurve(to: CGPoint(x: center.x - sparkR, y: center.y), control: CGPoint(x: center.x - cOff, y: center.y + cOff))
            spark.addQuadCurve(to: CGPoint(x: center.x, y: center.y - sparkR), control: CGPoint(x: center.x - cOff, y: center.y - cOff))
            spark.closeSubpath()

            ctx.fill(spark, with: .color(Color(red: 0.94, green: 1.0, blue: 0.96)))
        }
        .frame(width: size, height: size)
    }
}
