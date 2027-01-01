import SwiftUI

import AppKit

// MARK: - Design Tokens

enum ArinTheme {
    /// A colour that follows the system appearance.
    private static func adaptive(dark: (Double, Double, Double, Double), light: (Double, Double, Double, Double)) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let c = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }

    static let canvas = adaptive(dark: (0.065, 0.072, 0.09, 1), light: (0.97, 0.975, 0.98, 1))
    /// Text and neutral fills: white on dark, near-black on light.
    static let ink = adaptive(dark: (1, 1, 1, 1), light: (0.07, 0.09, 0.12, 1))
    /// Text on top of an accent-coloured button.
    static let onAccent = adaptive(dark: (0, 0, 0, 1), light: (1, 1, 1, 1))
    static let sunken = adaptive(dark: (0, 0, 0, 0.2), light: (0, 0, 0, 0.035))
    static let cardFill = ink.opacity(0.045)
    static let cardStroke = ink.opacity(0.08)
    static let turkuaz = adaptive(dark: (0.20, 0.86, 0.92, 1), light: (0.0, 0.45, 0.53, 1))
    static let emerald = adaptive(dark: (0.18, 0.86, 0.56, 1), light: (0.02, 0.48, 0.30, 1))
    static let gold = adaptive(dark: (0.98, 0.78, 0.34, 1), light: (0.60, 0.38, 0.0, 1))
    static let coral = adaptive(dark: (0.98, 0.42, 0.46, 1), light: (0.78, 0.16, 0.22, 1))
    static let violet = adaptive(dark: (0.64, 0.52, 0.98, 1), light: (0.40, 0.28, 0.80, 1))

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
    var color: Color = ArinTheme.ink
    /// The scan stopped early, so the size is a lower bound.
    var isPartial = false

    var body: some View {
        Text((isPartial ? "≥ " : "") + ByteFormat.string(bytes))
            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(color.opacity(0.11))
            )
            .fixedSize()
            .help(isPartial ? L("Klasör çok büyük, ölçüm yarıda kesildi: gerçek boyut daha fazla.", "Folder is very large and the scan stopped early: the real size is higher.") : "")
    }
}

// MARK: - Circular Storage Gauge (Canvas, Zero Overhead)

struct StorageRingGauge: View {
    let usedRatio: Double
    let safeReclaimableRatio: Double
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
                ctx.stroke(track, with: .color(ArinTheme.ink.opacity(0.08)), lineWidth: lineW)

                // Used Arc
                let usedEnd = -90.0 + 360.0 * min(1.0, max(0.0, usedRatio))
                var usedArc = Path()
                usedArc.addArc(center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(usedEnd), clockwise: false)
                ctx.stroke(
                    usedArc,
                    with: .color(usedRatio > 0.85 ? ArinTheme.coral : ArinTheme.turkuaz),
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
                    .foregroundStyle(ArinTheme.ink)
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
                    .fill(ArinTheme.ink.opacity(0.06))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(ArinTheme.ink.opacity(0.08), lineWidth: 1))
            )
        }
        .frame(height: height + 6)
    }
}

// MARK: - Compact List Row

/// One-line row used by every cleanup list. The path appears on hover, details in the tooltip.
struct ItemRow<Badges: View>: View {
    let title: String
    let icon: String
    var tint: Color
    var path: String? = nil
    var detail: String = ""
    let bytes: Int64
    var isPartial = false
    let isStaged: Bool
    var canStage = true
    let onToggle: () -> Void
    @ViewBuilder var badges: Badges

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 20)
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(ArinTheme.ink)
                .lineLimit(1)
                .layoutPriority(1)
            badges
            if isHovered, let path {
                Text(ByteFormat.shortPath(path))
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.5))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 8)
            if let path { RevealFinderButton(path: path).opacity(isHovered ? 1 : 0.35) }
            SizePill(bytes: bytes, color: tint, isPartial: isPartial)
            BasketToggleButton(isStaged: isStaged, disabled: !canStage, action: onToggle)
        }
        .padding(.horizontal, 11)
        .frame(height: 38)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isStaged ? ArinTheme.emerald.opacity(0.10) : ArinTheme.ink.opacity(isHovered ? 0.07 : 0.035))
        )
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .help([detail, path.map(ByteFormat.shortPath) ?? ""].filter { !$0.isEmpty }.joined(separator: "\n"))
    }
}

/// Small coloured label beside a row title.
struct Tag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.13)))
            .fixedSize()
    }
}

struct EmptyNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12.5))
            .foregroundStyle(ArinTheme.ink.opacity(0.55))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
    }
}

// MARK: - Reusable Row Actions

struct BasketToggleButton: View {
    let isStaged: Bool
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isStaged ? "checkmark.circle.fill" : "plus.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(isStaged ? ArinTheme.emerald : ArinTheme.ink.opacity(0.6))
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.3 : 1)
        .help(isStaged ? L("Sepetten Çıkar", "Unstage") : L("Sepete Ekle", "Stage"))
        .accessibilityLabel(isStaged ? L("Sepetten Çıkar", "Unstage") : L("Sepete Ekle", "Stage"))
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
                .foregroundStyle(ArinTheme.ink.opacity(0.65))
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(ArinTheme.ink.opacity(0.07)))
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
                .foregroundStyle(ArinTheme.ink.opacity(0.82))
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
