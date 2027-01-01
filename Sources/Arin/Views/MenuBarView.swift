import SwiftUI
import AppKit

struct MenuBarView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                HStack(spacing: 7) {
                    ArinEmblem(isScanning: coordinator.isScanning, size: 22)
                    Text("Arın")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                Spacer()
                Text("%\(coordinator.volumeStats.usedPercent) \(L("dolu", "used"))")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(coordinator.volumeStats.usedRatio > 0.85 ? ArinTheme.coral : ArinTheme.turkuaz)
            }

            // SSD bar
            VStack(alignment: .leading, spacing: 5) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(ArinTheme.ink.opacity(0.10))
                        Capsule()
                            .fill(LinearGradient(colors: [ArinTheme.turkuaz, coordinator.volumeStats.usedRatio > 0.85 ? ArinTheme.coral : ArinTheme.emerald], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(6, CGFloat(coordinator.volumeStats.usedRatio) * geo.size.width))
                    }
                }
                .frame(height: 8)

                HStack {
                    Text("\(ByteFormat.string(coordinator.volumeStats.rawAvailableBytes)) \(L("boş", "free"))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(ArinTheme.emerald)
                    Spacer()
                    Text(ByteFormat.string(coordinator.volumeStats.totalBytes))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            // Summary rows
            HStack {
                Label(L("Saf Önbellekler", "Safe Caches"), systemImage: "sparkles")
                    .font(.system(size: 11.5))
                    .foregroundStyle(ArinTheme.emerald)
                Spacer()
                Text(ByteFormat.string(coordinator.pureSafeCacheBytes))
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
            }

            HStack {
                Label(L("Uygulama Artıkları", "App Orphans"), systemImage: "tray.and.arrow.up.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(ArinTheme.gold)
                Spacer()
                Text(ByteFormat.string(coordinator.totalOrphanBytes))
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
            }

            HStack {
                Label(L("Kurulu Uygulamalar", "Installed Apps"), systemImage: "square.grid.2x2.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(coordinator.apps.count)")
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
            }

            Button {
                coordinator.startFullScan()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(ArinTheme.turkuaz)
                    Text(coordinator.isScanning ? L("Taranıyor...", "Scanning...") : L("Sistemi Yeniden Tara", "Rescan System"))
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(ArinTheme.ink.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .disabled(coordinator.isScanning)

            Divider()

            HStack {
                Button(L("Arın Stüdyoyu Aç", "Open Arın Studio")) {
                    NSApp.activate(ignoringOtherApps: true)
                    if let win = NSApp.windows.first(where: { $0.title == "Arın" || $0.canBecomeMain }) {
                        win.makeKeyAndOrderFront(nil)
                    } else {
                        openWindow(id: "main")
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Spacer()

                Button(L("Çıkış", "Quit")) {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: 280)
    }
}
