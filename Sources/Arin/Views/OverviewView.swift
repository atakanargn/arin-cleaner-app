import SwiftUI

struct OverviewView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager
    @Binding var selectedTab: ArinTab
    @Binding var showBasketSheet: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if coordinator.isScanning && coordinator.apps.isEmpty {
                    ScanningBanner(message: coordinator.scanStageLabel)
                }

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
                        selectedTab = .safeCache
                    }

                    kpiCard(
                        title: L("Uygulama Artıkları", "App Orphans"),
                        subtitle: L("\(coordinator.orphans.count) kaldırılmış kalıntı", "\(coordinator.orphans.count) uninstalled leftovers"),
                        bytes: coordinator.totalOrphanBytes,
                        icon: "tray.and.arrow.up.fill",
                        accent: ArinTheme.gold
                    ) {
                        selectedTab = .orphans
                    }

                    kpiCard(
                        title: L("Proje Build Çıktıları", "Project Builds"),
                        subtitle: L("node_modules / build / .build", "node_modules / build / .build"),
                        bytes: coordinator.totalProjectArtifactBytes,
                        icon: "hammer.fill",
                        accent: ArinTheme.turkuaz
                    ) {
                        selectedTab = .devProjects
                    }

                    kpiCard(
                        title: L("Toplam Potansiyel", "Total Potential"),
                        subtitle: L("Saf + Manuel İnceleme", "Safe + Manual Review"),
                        bytes: coordinator.allCacheReclaimableBytes + coordinator.totalOrphanBytes + coordinator.totalProjectArtifactBytes,
                        icon: "bolt.shield.fill",
                        accent: ArinTheme.violet
                    ) {
                        selectedTab = .diskMap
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
                                .foregroundStyle(.white)
                        }
                        Text(L("Yalnızca kapalı uygulamaların doğrulanmış saf önbelleklerini Temizlik Sepetine ekler; onaylamadan hiçbir dosya silinmez.", "Stages only verified pure caches of closed apps into the Clean Basket; nothing is touched until you confirm."))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.6))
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
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8.5)
                        .background(Capsule().fill(ArinTheme.emerald))
                    }
                    .buttonStyle(.plain)
                    .disabled(coordinator.pureSafeCacheBytes == 0)
                }
                .glassCard(highlightBorder: ArinTheme.emerald.opacity(0.32))

                // Bottom Split: Biggest Installed Apps vs Biggest Orphans/Caches
                HStack(alignment: .top, spacing: 14) {
                    topAppsCard
                    topDiscoveriesCard
                }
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
                usedText: "\(ByteFormat.compact(stats.usedBytes)) / \(ByteFormat.compact(stats.totalBytes))",
                freeText: ByteFormat.string(stats.rawAvailableBytes),
                size: 152
            )

            VStack(spacing: 5) {
                statRow(L("Kullanılan", "Used"), ByteFormat.string(stats.usedBytes), .white)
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
                        .foregroundStyle(.white)
                    Text(L("Fiziksel blok ölçümü (APFS mount çift sayımı olmadan)", "Physical block measurement (no APFS mount double-counting)"))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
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
                            .foregroundStyle(.white.opacity(0.84))
                            .lineLimit(1)
                        Spacer()
                        Text(ByteFormat.string(cat.bytes))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.04)))
                }
            }
        }
        .glassCard()
    }

    private func kpiCard(title: String, subtitle: String, bytes: Int64, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(accent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.35))
                }
                Text(ByteFormat.string(bytes))
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard()
        }
        .buttonStyle(.plain)
    }

    private var topAppsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("En Çok Yer Kaplayan Uygulamalar (Bileşenler Dahil)", "Heaviest Installed Apps (Incl. Components)"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button(L("Tümü", "View All")) {
                    selectedTab = .apps
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ArinTheme.gold)
            }

            if coordinator.apps.isEmpty {
                Text(L("Uygulamalar taranıyor...", "Scanning apps..."))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.vertical, 12)
            } else {
                ForEach(coordinator.apps.prefix(7)) { app in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 1.5) {
                            HStack(spacing: 6) {
                                Text(app.name)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                                if app.isRunning {
                                    Circle().fill(ArinTheme.emerald).frame(width: 5.5, height: 5.5)
                                }
                            }
                            Text("App \(ByteFormat.compact(app.bundleBytes)) · Cache \(ByteFormat.compact(app.cacheBytes)) · \(app.components.count) \(L("bileşen", "parts"))")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer()
                        SizePill(bytes: app.totalBytes, color: ArinTheme.gold)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private var topDiscoveriesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("Öne Çıkan Büyük Kazançlar (Manuel İnceleme)", "Top Space-Saving Findings"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button(L("Artıklar", "Orphans")) {
                    selectedTab = .orphans
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ArinTheme.coral)
            }

            let combined = buildHighlights()
            if combined.isEmpty {
                Text(L("Analiz ediliyor...", "Analyzing..."))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.vertical, 12)
            } else {
                ForEach(combined.prefix(7)) { h in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(h.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                SafetyBadge(tier: h.safety, compact: true)
                            }
                            Text(ByteFormat.shortPath(h.path))
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.45))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Spacer()
                        SizePill(bytes: h.bytes, color: h.safety.color)
                    }
                    .padding(.vertical, 3.5)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private struct HighlightRow: Identifiable {
        let id: String
        let title: String
        let path: String
        let bytes: Int64
        let safety: SafetyTier
    }

    private func buildHighlights() -> [HighlightRow] {
        var rows: [HighlightRow] = []
        for o in coordinator.orphans.prefix(4) {
            rows.append(HighlightRow(id: "o:\(o.id)", title: o.appName, path: o.path, bytes: o.physicalBytes, safety: .orphan))
        }
        for c in coordinator.cacheItems.prefix(4) {
            rows.append(HighlightRow(id: "c:\(c.id)", title: c.title, path: c.path ?? "CLI", bytes: c.physicalBytes, safety: c.safety))
        }
        for a in coordinator.advisories.prefix(2) where a.physicalBytes > 0 {
            rows.append(HighlightRow(id: "a:\(a.id)", title: a.title, path: a.path, bytes: a.physicalBytes, safety: .systemProtected))
        }
        return rows.sorted { $0.bytes > $1.bytes }
    }

    private func statRow(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.55))
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}
