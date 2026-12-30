import SwiftUI

// MARK: - Design Tokens (Yaldır Obsidian Glass System)

enum ArinTheme {
    static let canvas = Color(red: 0.045, green: 0.052, blue: 0.072)
    static let cardFill = Color.white.opacity(0.048)
    static let cardHoverFill = Color.white.opacity(0.08)
    static let cardStroke = Color.white.opacity(0.085)
    static let turkuaz = Color(red: 0.20, green: 0.92, blue: 0.96)
    static let emerald = Color(red: 0.18, green: 0.86, blue: 0.56)
    static let gold = Color(red: 0.98, green: 0.78, blue: 0.34)
    static let coral = Color(red: 0.98, green: 0.42, blue: 0.46)
    static let violet = Color(red: 0.64, green: 0.52, blue: 0.98)

    static let treemapPalette: [Color] = [
        Color(red: 0.18, green: 0.78, blue: 0.88),
        Color(red: 0.20, green: 0.78, blue: 0.54),
        Color(red: 0.56, green: 0.48, blue: 0.95),
        Color(red: 0.94, green: 0.66, blue: 0.22),
        Color(red: 0.92, green: 0.38, blue: 0.52),
        Color(red: 0.28, green: 0.62, blue: 0.98),
        Color(red: 0.16, green: 0.72, blue: 0.68),
        Color(red: 0.82, green: 0.46, blue: 0.88),
        Color(red: 0.94, green: 0.52, blue: 0.30),
        Color(red: 0.44, green: 0.78, blue: 0.32)
    ]

    static func colorForIndex(_ index: Int) -> Color {
        treemapPalette[abs(index) % treemapPalette.count]
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14
    var highlightBorder: Color? = nil
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(ArinTheme.cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(highlightBorder ?? ArinTheme.cardStroke, lineWidth: highlightBorder != nil ? 1.3 : 1)
                    )
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 14, highlightBorder: Color? = nil, padding: CGFloat = 14) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, highlightBorder: highlightBorder, padding: padding))
    }
}

// MARK: - Badges

struct SafetyBadge: View {
    let tier: SafetyTier
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: tier.icon)
                .font(.system(size: compact ? 8.5 : 9.5, weight: .bold))
            Text(tier.title)
                .font(.system(size: compact ? 9.5 : 10, weight: .semibold))
        }
        .foregroundStyle(tier.color)
        .padding(.horizontal, compact ? 6 : 7.5)
        .padding(.vertical, compact ? 2.5 : 3)
        .background(
            Capsule()
                .fill(tier.color.opacity(0.14))
                .overlay(Capsule().stroke(tier.color.opacity(0.32), lineWidth: 0.8))
        )
    }
}

struct RunningWarningBadge: View {
    let appName: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.orange)
                .frame(width: 5.5, height: 5.5)
            Text(L("Açık: \(appName)", "Running: \(appName)"))
                .font(.system(size: 9.5, weight: .semibold))
        }
        .foregroundStyle(.orange)
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2.5)
        .background(
            Capsule()
                .fill(Color.orange.opacity(0.14))
                .overlay(Capsule().stroke(Color.orange.opacity(0.32), lineWidth: 0.8))
        )
    }
}

struct AdminAuthBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "key.fill")
                .font(.system(size: 8.5, weight: .bold))
            Text(L("Yönetici İzni", "Admin Auth"))
                .font(.system(size: 9.5, weight: .semibold))
        }
        .foregroundStyle(ArinTheme.gold)
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2.5)
        .background(
            Capsule()
                .fill(ArinTheme.gold.opacity(0.14))
                .overlay(Capsule().stroke(ArinTheme.gold.opacity(0.35), lineWidth: 0.8))
        )
    }
}

struct SizePill: View {
    let bytes: Int64
    var color: Color = .white

    var body: some View {
        Text(ByteFormat.string(bytes))
            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(color.opacity(0.11))
            )
    }
}

// MARK: - Circular Storage Gauge (Canvas, Zero Overhead)

struct StorageRingGauge: View {
    let usedRatio: Double
    let safeReclaimableRatio: Double
    let usedText: String
    let freeText: String
    var size: CGFloat = 152

    var body: some View {
        ZStack {
            Canvas { ctx, canvasSize in
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let radius = min(canvasSize.width, canvasSize.height) / 2 - 12
                let lineW: CGFloat = 14

                // Track
                var track = Path()
                track.addArc(center: center, radius: radius, startAngle: .degrees(0), endAngle: .degrees(360), clockwise: false)
                ctx.stroke(track, with: .color(Color.white.opacity(0.08)), lineWidth: lineW)

                // Used Arc
                let usedEnd = -90.0 + 360.0 * min(1.0, max(0.0, usedRatio))
                var usedArc = Path()
                usedArc.addArc(center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(usedEnd), clockwise: false)
                let usedGrad = Gradient(colors: usedRatio > 0.82
                    ? [ArinTheme.turkuaz, ArinTheme.gold, ArinTheme.coral]
                    : [ArinTheme.turkuaz, ArinTheme.emerald])
                ctx.stroke(
                    usedArc,
                    with: .conicGradient(usedGrad, center: center, angle: .degrees(-90)),
                    style: StrokeStyle(lineWidth: lineW, lineCap: .round)
                )

                // Reclaimable Safe Cache slice highlight on the tail of Used arc
                if safeReclaimableRatio > 0.005 {
                    let reclaimStart = max(-90.0, usedEnd - 360.0 * safeReclaimableRatio)
                    var reclaimArc = Path()
                    reclaimArc.addArc(center: center, radius: radius, startAngle: .degrees(reclaimStart), endAngle: .degrees(usedEnd), clockwise: false)
                    ctx.stroke(
                        reclaimArc,
                        with: .color(ArinTheme.emerald),
                        style: StrokeStyle(lineWidth: lineW - 4, lineCap: .round)
                    )
                }
            }
            .frame(width: size, height: size)

            VStack(spacing: 2) {
                Text("%\(Int((usedRatio * 100).rounded()))")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(usedText)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.72))
                Text("\(freeText) \(L("boş", "free"))")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(ArinTheme.emerald)
            }
        }
    }
}

// MARK: - Stacked Category Bar

struct CategoryStackedBar: View {
    let categories: [SpaceCategorySummary]
    let totalBytes: Int64
    var height: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let denom = max(1, Double(totalBytes))

            HStack(spacing: 2) {
                ForEach(categories) { cat in
                    let frac = max(0.008, Double(cat.bytes) / denom)
                    RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                        .fill(cat.color)
                        .frame(width: max(4, CGFloat(frac) * w - 2))
                }
                Spacer(minLength: 0)
            }
            .frame(height: height)
            .padding(3)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 1))
            )
        }
        .frame(height: height + 6)
    }
}

// MARK: - Reusable Row Actions

struct BasketToggleButton: View {
    let isStaged: Bool
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: isStaged ? "checkmark.circle.fill" : "plus.circle")
                    .font(.system(size: 11.5, weight: .semibold))
                Text(isStaged ? L("Sepette", "Staged") : L("Sepete Ekle", "Stage"))
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(isStaged ? .black : .white.opacity(0.85))
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isStaged ? ArinTheme.emerald : Color.white.opacity(0.09))
                    .overlay(Capsule().stroke(isStaged ? Color.clear : Color.white.opacity(0.14), lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.38 : 1)
    }
}

struct RevealFinderButton: View {
    let path: String

    var body: some View {
        Button {
            SafetyGuard.revealInFinder(path)
        } label: {
            Image(systemName: "folder")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.65))
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.white.opacity(0.07)))
        }
        .buttonStyle(.plain)
        .help(L("Finder'da Göster", "Reveal in Finder"))
    }
}

struct ScanningBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
                .controlSize(.small)
                .tint(ArinTheme.turkuaz)
            Text(message)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.82))
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(ArinTheme.turkuaz.opacity(0.10))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ArinTheme.turkuaz.opacity(0.26), lineWidth: 1))
        )
    }
}
