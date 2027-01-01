import SwiftUI

struct OverviewView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager
    @Binding var selectedTab: ArinTab
    @Binding var cleanSection: CleanSection
    @Binding var showBasketSheet: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if coordinator.isScanning && coordinator.apps.isEmpty {
                    ScanningBanner(message: coordinator.scanStageLabel)
                }

                if !coordinator.hasFullDiskAccess { accessCard }

                // Top Row: APFS Gauge + Category Breakdown Card
                HStack(alignment: .top, spacing: 14) {
                    apfsGaugeCard
                        .frame(width: 240)

                    categoryBreakdownCard
                        .frame(maxWidth: .infinity)
                }

                // Quick Reclaimable Highlights (4 KPI cards)
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    kpiCard(
                        title: L("Saf Önbellekler", "Pure Safe Caches"),
                        subtitle: L("Sıfır veri kaybı · anında", "Zero data loss · instant"),
                        bytes: coordinator.pureSafeCacheBytes,
                        icon: "sparkles",
                        accent: ArinTheme.emerald
                    ) {
                        open(.cache)
                    }

                    kpiCard(
                        title: L("Uygulama Artıkları", "App Orphans"),
                        subtitle: L("\(coordinator.orphans.count) kaldırılmış kalıntı", "\(coordinator.orphans.count) uninstalled leftovers"),
                        bytes: coordinator.totalOrphanBytes,
                        icon: "tray.and.arrow.up.fill",
                        accent: ArinTheme.gold
                    ) {
                        open(.orphans)
                    }

                    kpiCard(
                        title: L("Proje Build Çıktıları", "Project Builds"),
                        subtitle: L("node_modules / build / .build", "node_modules / build / .build"),
                        bytes: coordinator.totalProjectArtifactBytes,
                        icon: "hammer.fill",
                        accent: ArinTheme.turkuaz
                    ) {
                        open(.projects)
                    }

                    kpiCard(
                        title: coordinator.isEmptyingTrash ? L("Boşaltılıyor...", "Emptying...") : L("Çöpü Boşalt", "Empty Trash"),
                        subtitle: coordinator.trashBytes == nil
                            ? L("Finder'da açılır", "Opens in Finder")
                            : L("Taşınan dosyalar hâlâ yer kaplar", "Trashed files still use space"),
                        bytes: coordinator.trashBytes,
                        icon: "trash.fill",
                        accent: ArinTheme.violet
                    ) {
                        coordinator.emptyTrash()
                    }
                }

                // Quick Safe-Cache Action Banner
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 7) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundStyle(ArinTheme.emerald)
                            Text(L("Hızlı Saf Önbellek Temizliği (Kurulu Uygulamalara Zarar Vermez)", "Quick Pure-Cache Cleanup (Zero Damage to Installed Apps)"))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(ArinTheme.ink)
                        }
                        Text(L("Yalnızca kapalı uygulamaların doğrulanmış saf önbelleklerini Temizlik Sepetine ekler; onaylamadan hiçbir dosya silinmez.", "Stages only verified pure caches of closed apps into the Clean Basket; nothing is touched until you confirm."))
                            .font(.system(size: 11.5))
                            .foregroundStyle(ArinTheme.ink.opacity(0.6))
                    }

                    Spacer()

                    Button {
                        coordinator.stageAllPureSafeCaches(skipRunning: true)
                        showBasketSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 11.5, weight: .bold))
                            Text(L("Saf Cache'leri Sepete Al", "Stage Safe Caches"))
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(ArinTheme.onAccent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8.5)
                        .background(Capsule().fill(ArinTheme.emerald))
                    }
                    .buttonStyle(.plain)
                    .disabled(coordinator.pureSafeCacheBytes == 0)
                }
                .glassCard(highlightBorder: ArinTheme.emerald.opacity(0.32))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
    }

    private var apfsGaugeCard: some View {
        let stats = coordinator.volumeStats
        let safeFrac = stats.totalBytes > 0 ? Double(coordinator.pureSafeCacheBytes) / Double(stats.totalBytes) : 0

        return VStack(spacing: 12) {
            StorageRingGauge(
                usedRatio: stats.usedRatio,
                safeReclaimableRatio: safeFrac,
                freeText: ByteFormat.string(stats.rawAvailableBytes),
                size: 152
            )

            VStack(spacing: 5) {
                statRow(L("Kullanılan", "Used"), ByteFormat.string(stats.usedBytes), ArinTheme.ink)
                statRow(L("Gerçek Boş", "Raw Free"), ByteFormat.string(stats.rawAvailableBytes), ArinTheme.emerald)
                if stats.purgeableBytes > 10_000_000 {
                    statRow(L("APFS Purgeable", "APFS Purgeable"), ByteFormat.string(stats.purgeableBytes), ArinTheme.turkuaz)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .glassCard()
    }

    private var categoryBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Disk Alanı Dağılımı", "Disk Space Breakdown"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(ArinTheme.ink)
                    Text(L("Fiziksel blok ölçümü (APFS mount çift sayımı olmadan)", "Physical block measurement (no APFS mount double-counting)"))
                        .font(.system(size: 11))
                        .foregroundStyle(ArinTheme.ink.opacity(0.5))
                }
                Spacer()
                Button {
                    selectedTab = .diskMap
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chart.pie.fill")
                        Text(L("Haritada Gör", "Open Disk Map"))
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ArinTheme.turkuaz)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(ArinTheme.turkuaz.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }

            CategoryStackedBar(
                categories: coordinator.spaceCategories,
                totalBytes: max(coordinator.volumeStats.totalBytes, 1),
                height: 16
            )

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 8) {
                ForEach(coordinator.spaceCategories) { cat in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(cat.color)
                            .frame(width: 8, height: 8)
                        Text(cat.title)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(ArinTheme.ink.opacity(0.84))
                            .lineLimit(1)
                        Spacer()
                        Text(ByteFormat.string(cat.bytes))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(ArinTheme.ink)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(ArinTheme.ink.opacity(0.04)))
                }
            }
        }
        .glassCard()
    }

    private func kpiCard(title: String, subtitle: String, bytes: Int64?, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(accent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ArinTheme.ink.opacity(0.35))
                }
                Text(bytes.map(ByteFormat.string) ?? "—")
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ArinTheme.ink.opacity(0.9))
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(ArinTheme.ink.opacity(0.5))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
        }
        .buttonStyle(.plain)
    }

    private func open(_ section: CleanSection) {
        cleanSection = section
        selectedTab = .clean
    }

    private var accessCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.open.fill")
                .font(.system(size: 16))
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("Tek izin yeterli: Tam Disk Erişimi", "One permission is enough: Full Disk Access"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ArinTheme.ink)
                Text(L("Bir kez verin, macOS hatırlar. Listede Arın'ı açın, sonra yeniden başlatın. Vermezseniz korumalı klasörler atlanır.", "Grant it once and macOS remembers. Turn Arın on in the list, then relaunch. Without it, protected folders are skipped."))
                    .font(.system(size: 11.5))
                    .foregroundStyle(ArinTheme.ink.opacity(0.65))
            }
            Spacer()
            Button(L("Ayarları Aç", "Open Settings")) { SafetyGuard.openFullDiskAccessSettings() }
                .buttonStyle(.borderedProminent)
            Button(L("Yeniden Başlat", "Relaunch")) { SafetyGuard.relaunch() }
        }
        .controlSize(.small)
        .glassCard(highlightBorder: .orange.opacity(0.4))
    }

    private func statRow(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(ArinTheme.ink.opacity(0.55))
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}
