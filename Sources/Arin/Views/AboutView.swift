import SwiftUI

struct AboutView: View {
    @EnvironmentObject var lang: LanguageManager
    @Environment(\.dismiss) private var dismiss

    static let repoURL = URL(string: "https://github.com/atakanargn/arin-disk-studio")!
    static let versionString = "1.0.0"

    var showCloseButton: Bool = false

    var body: some View {
        VStack(spacing: 18) {
            if showCloseButton {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                }
            }

            ArinEmblem(isScanning: false, size: 78)

            VStack(spacing: 5) {
                Text("Arın")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("arin-disk-studio · v\(Self.versionString)")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ArinTheme.turkuaz)
            }

            Text(L(
                "macOS için ultra hafif, sıfır harici bağımlılıklı native disk görselleştirici, uygulama bileşen denetçisi ve sıfır zarar saf önbellek temizlik stüdyosu.",
                "Ultra-lightweight native macOS disk visualizer, app component inspector, and zero-damage cache cleanup studio built with pure SwiftUI & POSIX scanning."
            ))
            .font(.system(size: 12.5))
            .foregroundStyle(.white.opacity(0.72))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)

            VStack(spacing: 8) {
                infoRow(L("Geliştirici", "Developer"), "Atakan Argın")
                infoRow(L("Mimari", "Architecture"), "SwiftUI + AppKit + POSIX lstat")
                infoRow(L("Korumalar", "Safeguards"), "APFS st_dev · TCC · Trash Default")
                infoRow(L("Lisans", "License"), "MIT License")
            }
            .glassCard(cornerRadius: 13, padding: 14)

            Link(destination: Self.repoURL) {
                HStack(spacing: 9) {
                    Image(systemName: "link")
                        .font(.system(size: 13, weight: .bold))
                    Text("github.com/atakanargn/arin-disk-studio")
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11.5, weight: .bold))
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [ArinTheme.turkuaz, ArinTheme.emerald],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)
        }
        .padding(22)
        .background(ArinTheme.canvas)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.9))
        }
    }
}
