import SwiftUI
import AppKit

struct AppsView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    enum SortMode: String, CaseIterable, Identifiable {
        case totalSize
        case cacheSize
        case bundleSize
        case name

        var id: String { rawValue }
        @MainActor
        var title: String {
            switch self {
            case .totalSize: return L("Toplam Boyut", "Total Footprint")
            case .cacheSize: return L("Cache Boyutu", "Cache Size")
            case .bundleSize: return L(".app Boyutu", "Bundle Size")
            case .name: return L("İsim", "Name")
            }
        }
    }

    @State private var selectedAppID: String? = nil
    @State private var searchText: String = ""
    @State private var sortMode: SortMode = .totalSize

    private var filteredApps: [AppEntry] {
        let base = coordinator.apps.filter { app in
            if searchText.isEmpty { return true }
            let q = searchText.lowercased()
            return app.name.lowercased().contains(q) || app.bundleID.lowercased().contains(q)
        }
        switch sortMode {
        case .totalSize: return base.sorted { $0.totalBytes > $1.totalBytes }
        case .cacheSize: return base.sorted { $0.cacheBytes > $1.cacheBytes }
        case .bundleSize: return base.sorted { $0.bundleBytes > $1.bundleBytes }
        case .name: return base.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }

    private var selectedApp: AppEntry? {
        if let id = selectedAppID, let hit = filteredApps.first(where: { $0.id == id }) {
            return hit
        }
        return filteredApps.first
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left column: Installed apps list
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11))
                            .foregroundStyle(ArinTheme.ink.opacity(0.45))
                        TextField(L("Uygulama veya Bundle ID ara...", "Search app or Bundle ID..."), text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(ArinTheme.ink.opacity(0.06))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ArinTheme.ink.opacity(0.1), lineWidth: 1))
                    )

                    HStack {
                        Text("\(filteredApps.count) \(L("uygulama", "apps"))")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(ArinTheme.ink.opacity(0.5))
                        Spacer()
                        Picker("", selection: $sortMode) {
                            ForEach(SortMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .controlSize(.small)
                    }
                }
                .padding(12)

                Divider().overlay(ArinTheme.ink.opacity(0.07))

                ScrollView {
                    LazyVStack(spacing: 6) {
                        let maxFootprint = max(Int64(1), filteredApps.map(\.totalBytes).max() ?? 1)
                        ForEach(filteredApps) { app in
                            appListRow(app, maxFootprint: maxFootprint, isSelected: selectedApp?.id == app.id)
                        }
                    }
                    .padding(10)
                }
            }
            .frame(width: 340)
            .background(ArinTheme.sunken)

            Divider().overlay(ArinTheme.ink.opacity(0.07))

            // Right column: Component inspector
            if let app = selectedApp {
                appDetailPane(app)
            } else {
                VStack(spacing: 10) {
                    ProgressView().tint(ArinTheme.gold)
                    Text(L("Uygulamalar ve bileşenleri taranıyor...", "Scanning apps and components..."))
                        .font(.system(size: 12.5))
                        .foregroundStyle(ArinTheme.ink.opacity(0.55))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func appListRow(_ app: AppEntry, maxFootprint: Int64, isSelected: Bool) -> some View {
        Button {
            selectedAppID = app.id
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 9) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: app.bundlePath))
                        .resizable()
                        .frame(width: 28, height: 28)

                    VStack(alignment: .leading, spacing: 1.5) {
                        HStack(spacing: 5) {
                            Text(app.name)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(ArinTheme.ink)
                                .lineLimit(1)
                            if app.isRunning {
                                Circle()
                                    .fill(ArinTheme.emerald)
                                    .frame(width: 5.5, height: 5.5)
                            }
                        }
                        Text("v\(app.version) · \(app.components.count) \(L("bileşen", "parts"))")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(ArinTheme.ink.opacity(0.45))
                            .lineLimit(1)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 1) {
                        Text((app.isPartial ? "≥ " : "") + ByteFormat.string(app.totalBytes))
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isSelected ? ArinTheme.gold : ArinTheme.ink)
                        if app.cacheBytes > 1_000_000 {
                            Text("Cache \(ByteFormat.compact(app.cacheBytes))")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ArinTheme.emerald)
                        }
                    }
                }

                // Mini footprint proportion bar
                GeometryReader { geo in
                    let w = max(1, geo.size.width)
                    let totalFrac = min(1.0, Double(app.totalBytes) / Double(maxFootprint))
                    let cacheFrac = app.totalBytes > 0 ? Double(app.cacheBytes) / Double(app.totalBytes) : 0
                    ZStack(alignment: .leading) {
                        Capsule().fill(ArinTheme.ink.opacity(0.06))
                        Capsule()
                            .fill(ArinTheme.gold.opacity(0.65))
                            .frame(width: max(3, CGFloat(totalFrac) * w))
                        if cacheFrac > 0.02 {
                            Capsule()
                                .fill(ArinTheme.emerald)
                                .frame(width: max(3, CGFloat(totalFrac * cacheFrac) * w))
                        }
                    }
                }
                .frame(height: 3.5)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? ArinTheme.ink.opacity(0.11) : ArinTheme.ink.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(isSelected ? ArinTheme.gold.opacity(0.55) : ArinTheme.ink.opacity(0.06), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func appDetailPane(_ app: AppEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header card
                HStack(spacing: 14) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: app.bundlePath))
                        .resizable()
                        .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(app.name)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(ArinTheme.ink)
                            Text("v\(app.version)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ArinTheme.ink.opacity(0.55))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(ArinTheme.ink.opacity(0.08)))
                            if app.isRunning {
                                RunningWarningBadge(appName: L("Çalışıyor", "Running"))
                            }
                        }
                        Text("\(app.bundleID)  ·  \(app.bundlePath)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(ArinTheme.ink.opacity(0.45))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer()

                    RevealFinderButton(path: app.bundlePath)

                    if app.cacheBytes > 0 {
                        Button {
                            for c in app.components where c.safety == .safeCache {
                                coordinator.addToBasketIfMissing(coordinator.basketItem(from: c, app: app))
                            }
                        } label: {
                            Label(L("Sadece Cache'leri Sepete Ekle", "Stage Caches Only"), systemImage: "sparkles")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(ArinTheme.onAccent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7.5)
                                .background(Capsule().fill(ArinTheme.emerald))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .glassCard()

                // 3 Metric Summary Boxes
                HStack(spacing: 12) {
                    appMetricBox(L("Toplam Ayak İzi", "Total Footprint"), app.totalBytes, ArinTheme.gold)
                    appMetricBox(L("Uygulama (.app)", "App Bundle"), app.bundleBytes, ArinTheme.ink)
                    appMetricBox(L("Saf Önbellek", "Safe Cache"), app.cacheBytes, ArinTheme.emerald)
                    appMetricBox(L("Veri & SDK", "Data & SDK"), app.dataBytes, ArinTheme.turkuaz)
                }

                // Components list
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L("Tespit Edilen Bileşenler (\(app.components.count))", "Detected Components (\(app.components.count))"))
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(ArinTheme.ink)
                        Spacer()
                        if app.hasTCCProtected && !coordinator.hasFullDiskAccess {
                            Button {
                                SafetyGuard.openFullDiskAccessSettings()
                            } label: {
                                Label(L("Korumalı Container'lar için FDA Aç", "Enable FDA for Protected Containers"), systemImage: "lock.shield")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(.orange)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Bundle entry (always read-only info row so users don't accidentally nuke an installed app)
                    HStack(spacing: 11) {
                        Image(systemName: AppComponentKind.bundle.icon)
                            .font(.system(size: 13))
                            .foregroundStyle(ArinTheme.ink.opacity(0.7))
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("\(app.name).app")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(ArinTheme.ink)
                                Text(L("Kurulu Uygulama", "Installed Bundle"))
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(ArinTheme.ink.opacity(0.6))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(ArinTheme.ink.opacity(0.08)))
                            }
                            Text(app.bundlePath)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(ArinTheme.ink.opacity(0.42))
                        }
                        Spacer()
                        SizePill(bytes: app.bundleBytes, color: ArinTheme.ink)
                        RevealFinderButton(path: app.bundlePath)
                    }
                    .padding(11)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(ArinTheme.ink.opacity(0.04))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(ArinTheme.ink.opacity(0.07), lineWidth: 1))
                    )

                    if app.components.isEmpty {
                        Text(L("Ek kullanıcı kütüphanesi bileşeni tespit edilmedi (veya çok küçük).", "No additional library components detected."))
                            .font(.system(size: 11.5))
                            .foregroundStyle(ArinTheme.ink.opacity(0.48))
                            .padding(.vertical, 12)
                    } else {
                        ForEach(app.components) { comp in
                            componentRow(comp, app: app)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func appMetricBox(_ title: String, _ bytes: Int64, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(ArinTheme.ink.opacity(0.5))
            Text(ByteFormat.string(bytes))
                .font(.system(size: 15.5, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 11, padding: 11)
    }

    private func componentRow(_ comp: AppComponent, app: AppEntry) -> some View {
        let basketItem = coordinator.basketItem(from: comp, app: app)
        let staged = coordinator.isInBasket(basketItem.id)
        let canStage = coordinator.canStage(comp.path) && comp.safety != .systemProtected

        return HStack(spacing: 11) {
            Image(systemName: comp.kind.icon)
                .font(.system(size: 13))
                .foregroundStyle(comp.safety.color)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(comp.label)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ArinTheme.ink)
                    SafetyBadge(tier: comp.safety, compact: true)
                    if comp.isTCCProtected {
                        Text(L("TCC Korumalı", "TCC Protected"))
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 5.5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.orange.opacity(0.16)))
                    }
                }
                Text(ByteFormat.shortPath(comp.path))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.42))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            if comp.isTCCProtected && comp.physicalBytes == 0 {
                Text("—")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.orange)
            } else {
                SizePill(bytes: comp.physicalBytes, color: comp.safety.color, isPartial: comp.isPartial)
            }

            RevealFinderButton(path: comp.path)

            BasketToggleButton(isStaged: staged, disabled: !canStage) {
                coordinator.toggleBasketItem(basketItem)
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(staged ? ArinTheme.emerald.opacity(0.08) : ArinTheme.ink.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(staged ? ArinTheme.emerald.opacity(0.45) : ArinTheme.ink.opacity(0.07), lineWidth: 1)
                )
        )
    }
}
