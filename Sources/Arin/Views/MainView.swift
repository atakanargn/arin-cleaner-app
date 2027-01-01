import SwiftUI

enum ArinTab: String, CaseIterable, Identifiable {
    case overview, clean, apps, diskMap

    var id: String { rawValue }

    @MainActor
    var title: String {
        switch self {
        case .overview: return L("Özet", "Overview")
        case .clean: return L("Temizle", "Clean")
        case .apps: return L("Uygulamalar", "Apps")
        case .diskMap: return L("Harita", "Map")
        }
    }

    var icon: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.33percent"
        case .clean: return "sparkles"
        case .apps: return "square.grid.2x2.fill"
        case .diskMap: return "chart.pie.fill"
        }
    }
}

struct MainView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    @State private var selectedTab: ArinTab
    private let initialDiskMapStyle: DiskMapView.MapVisualStyle
    @State private var cleanSection: CleanSection
    @State private var showFDAPopover = false
    @State private var showConsolePopover = false
    @State private var showBasketSheet = false
    @State private var showAboutSheet = false

    init(
        initialTab: ArinTab = .overview,
        initialDiskMapStyle: DiskMapView.MapVisualStyle = .treemap,
        initialSection: CleanSection = .cache
    ) {
        _selectedTab = State(initialValue: initialTab)
        self.initialDiskMapStyle = initialDiskMapStyle
        _cleanSection = State(initialValue: initialSection)
    }

    var body: some View {
        ZStack(alignment: .top) {
            ArinTheme.canvas
                .ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 22)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                tabBar
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)

                Divider()
                    .overlay(ArinTheme.ink.opacity(0.07))

                Group {
                    switch selectedTab {
                    case .overview:
                        OverviewView(selectedTab: $selectedTab, cleanSection: $cleanSection, showBasketSheet: $showBasketSheet)
                    case .clean:
                        CleanView(section: $cleanSection)
                    case .apps:
                        AppsView()
                    case .diskMap:
                        DiskMapView(initialVisualStyle: initialDiskMapStyle)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                footerBar
            }
        }
        .sheet(isPresented: $showBasketSheet) {
            StagingBasketSheet()
                .environmentObject(coordinator)
                .environmentObject(lang)
                .frame(minWidth: 640, minHeight: 500)
        }
        .sheet(isPresented: $showAboutSheet) {
            AboutView(showCloseButton: true)
                .environmentObject(lang)
                .frame(width: 420, height: 420)
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                ArinEmblem(isScanning: coordinator.isScanning, size: 36)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Arın")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(ArinTheme.ink)
                    HStack(spacing: 6) {
                        Text(coordinator.volumeStats.volumeName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(ArinTheme.ink.opacity(0.55))
                        if coordinator.volumeStats.totalBytes > 0 {
                            Text("· \(ByteFormat.string(coordinator.volumeStats.rawAvailableBytes)) \(L("boş", "free")) / \(ByteFormat.string(coordinator.volumeStats.totalBytes))")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(coordinator.volumeStats.usedRatio > 0.85 ? ArinTheme.gold : ArinTheme.turkuaz)
                        }
                    }
                }
            }
            .padding(.leading, 56)

            Spacer()

            // Live TR / EN language switcher pill
            HStack(spacing: 2) {
                ForEach(AppLanguage.allCases) { item in
                    let active = (lang.language == item)
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) {
                            lang.language = item
                        }
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(active ? ArinTheme.canvas : ArinTheme.ink.opacity(0.6))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4.5)
                            .background(Capsule().fill(active ? ArinTheme.ink : Color.clear))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2.5)
            .background(
                Capsule()
                    .fill(ArinTheme.ink.opacity(0.07))
                    .overlay(Capsule().stroke(ArinTheme.ink.opacity(0.1), lineWidth: 1))
            )

            // Full Disk Access status pill
            Button {
                coordinator.refreshVolumeAndPermissions()
                showFDAPopover.toggle()
            } label: {
                HStack(spacing: 7) {
                    Circle()
                        .fill(coordinator.hasFullDiskAccess ? ArinTheme.emerald : Color.orange)
                        .frame(width: 7.5, height: 7.5)
                    Text(coordinator.hasFullDiskAccess ? L("Tam Disk Erişimi", "Full Disk Access") : L("Kısıtlı Erişim (TCC)", "Limited Access (TCC)"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(ArinTheme.ink.opacity(0.9))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(ArinTheme.ink.opacity(0.45))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(ArinTheme.ink.opacity(0.07))
                        .overlay(Capsule().stroke(ArinTheme.ink.opacity(0.1), lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showFDAPopover, arrowEdge: .bottom) {
                fdaPopoverView
            }

            // Primary Scan / Rescan Button
            Button {
                coordinator.startFullScan()
            } label: {
                HStack(spacing: 7) {
                    if coordinator.isScanning {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(ArinTheme.canvas)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12, weight: .bold))
                    }
                    Text(coordinator.isScanning ? L("Taranıyor", "Scanning") : L("Tara", "Scan"))
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .foregroundStyle(ArinTheme.canvas)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(ArinTheme.ink))
            }
            .buttonStyle(.plain)
            .disabled(coordinator.isScanning)
        }
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(ArinTab.allCases) { tab in
                let isSelected = (selectedTab == tab)
                let badgeText = tabBadge(for: tab)

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 11, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                        if let badge = badgeText {
                            Text(badge)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(isSelected ? ArinTheme.onAccent : ArinTheme.ink.opacity(0.75))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(
                                    Capsule().fill(isSelected ? ArinTheme.turkuaz : ArinTheme.ink.opacity(0.11))
                                )
                        }
                    }
                    .foregroundStyle(isSelected ? ArinTheme.ink : ArinTheme.ink.opacity(0.58))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isSelected ? ArinTheme.ink.opacity(0.13) : Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(isSelected ? ArinTheme.ink.opacity(0.18) : Color.clear, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(ArinTheme.ink.opacity(0.045))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(ArinTheme.ink.opacity(0.07), lineWidth: 1)
                )
        )
    }

    private func tabBadge(for tab: ArinTab) -> String? {
        switch tab {
        case .clean:
            let total = coordinator.allCacheReclaimableBytes + coordinator.totalOrphanBytes + coordinator.totalProjectArtifactBytes
            return total > 0 ? ByteFormat.compact(total) : nil
        case .apps:
            return coordinator.apps.isEmpty ? nil : "\(coordinator.apps.count)"
        default:
            return nil
        }
    }

    // MARK: - Footer Bar

    private var footerBar: some View {
        HStack(spacing: 10) {
            if coordinator.isScanning {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini).tint(ArinTheme.turkuaz)
                    Text(coordinator.scanStageLabel)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(ArinTheme.turkuaz)
                        .lineLimit(1)
                }
            } else if let summary = coordinator.lastCleanupSummary {
                Text(summary)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(ArinTheme.emerald)
                    .lineLimit(1)
            } else if coordinator.lastScanDuration > 0 {
                Text(String(format: L("Son tarama: %.1fs · %d uygulama · %d saf cache", "Last scan: %.1fs · %d apps · %d caches"), coordinator.lastScanDuration, coordinator.apps.count, coordinator.cacheItems.count))
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.45))
            } else {
                Text(L("Arın · Sıfır Zarar Disk Analiz & Temizlik Stüdyosu", "Arın · Zero-Damage Disk Analysis & Cleanup Studio"))
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.38))
            }

            Spacer()

            // Staging Basket Pill Button
            Button {
                showBasketSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "trash.circle.fill")
                        .font(.system(size: 12))
                    Text("\(L("Temizlik Sepeti", "Clean Basket")) (\(coordinator.basket.count))")
                        .font(.system(size: 11, weight: .bold))
                    if coordinator.basketTotalBytes > 0 {
                        Text("· \(ByteFormat.string(coordinator.basketTotalBytes))")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    }
                }
                .foregroundStyle(coordinator.basket.isEmpty ? ArinTheme.ink.opacity(0.6) : ArinTheme.onAccent)
                .padding(.horizontal, 11)
                .padding(.vertical, 4.5)
                .background(
                    Capsule()
                        .fill(coordinator.basket.isEmpty ? ArinTheme.ink.opacity(0.08) : ArinTheme.emerald)
                )
            }
            .buttonStyle(.plain)

            // About
            Button {
                showAboutSheet = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 10.5))
                    Text(L("Hakkında", "About"))
                        .font(.system(size: 10.5, weight: .medium))
                }
                .foregroundStyle(ArinTheme.ink.opacity(0.55))
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(ArinTheme.ink.opacity(0.06)))
            }
            .buttonStyle(.plain)

            // Console Log Popover
            Button {
                showConsolePopover.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "terminal")
                        .font(.system(size: 10))
                    Text("\(L("Günlük", "Console")) (\(coordinator.actionLog.count))")
                        .font(.system(size: 10.5, design: .monospaced))
                }
                .foregroundStyle(ArinTheme.ink.opacity(0.55))
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(ArinTheme.ink.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showConsolePopover, arrowEdge: .top) {
                consolePopoverView
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 8)
        .background(ArinTheme.sunken)
    }

    // MARK: - Popovers

    private var fdaPopoverView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: coordinator.hasFullDiskAccess ? "checkmark.shield.fill" : "lock.shield.fill")
                    .foregroundStyle(coordinator.hasFullDiskAccess ? ArinTheme.emerald : .orange)
                Text(L("Tam Disk Erişimi (Full Disk Access)", "Full Disk Access (TCC)"))
                    .font(.system(size: 12.5, weight: .bold))
            }

            Text(coordinator.hasFullDiskAccess
                ? L("Arın, WhatsApp/Safari gibi korumalı Container'lar dahil tüm dizin boyutlarını takılmadan ölçebilir.", "Arın can measure all directories including protected app Containers without prompts.")
                : L("Bir kez Tam Disk Erişimi verin; Arın başka izin istemez ve macOS bunu hatırlar. İzin, Arın yeniden başlayınca geçerli olur. İzin yokken korumalı klasörler sorulmadan atlanır.", "Grant Full Disk Access once: Arın asks for nothing else and macOS remembers it. It takes effect after Arın relaunches. Without it, protected folders are skipped without asking.")
            )
            .font(.system(size: 11.5))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            HStack {
                Button(L("Sistem Ayarlarını Aç", "Open System Settings")) {
                    SafetyGuard.openFullDiskAccessSettings()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Spacer()

                Button(L("Arın'ı Yeniden Başlat", "Relaunch Arın")) {
                    SafetyGuard.relaunch()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 340)
    }

    private var consolePopoverView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("İşlem ve Tarama Günlüğü", "Action & Scan Console"))
                    .font(.system(size: 12.5, weight: .bold))
                Spacer()
                Button(L("Temizle", "Clear")) {
                    coordinator.clearLog()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            if coordinator.actionLog.isEmpty {
                Text(L("Henüz işlem kaydı yok.", "No events logged yet."))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(coordinator.actionLog) { entry in
                            HStack(alignment: .top, spacing: 8) {
                                Text(entry.level.rawValue)
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundStyle(entry.level.color)
                                    .frame(width: 30, alignment: .leading)
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack {
                                        Text(entry.title)
                                            .font(.system(size: 10.5, weight: .semibold))
                                        Spacer()
                                        if entry.bytesReclaimed > 0 {
                                            Text("+\(ByteFormat.string(entry.bytesReclaimed))")
                                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(ArinTheme.emerald)
                                        }
                                        Text(entry.timeString)
                                            .font(.system(size: 9, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(entry.detail)
                                        .font(.system(size: 9.5, design: .monospaced))
                                        .foregroundStyle(ArinTheme.ink.opacity(0.65))
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 4)
                            .padding(.horizontal, 7)
                            .background(RoundedRectangle(cornerRadius: 6).fill(ArinTheme.ink.opacity(0.05)))
                        }
                    }
                }
                .frame(height: 260)
            }
        }
        .padding(12)
        .frame(width: 440)
    }
}
