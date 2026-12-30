import SwiftUI

struct SafeCacheView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager
    @Binding var showBasketSheet: Bool

    @State private var selectedCategory: CacheCategory? = nil
    @State private var onlyPureSafe: Bool = false
    @State private var searchText: String = ""

    private var filteredItems: [CleanableItem] {
        coordinator.cacheItems.filter { item in
            if let cat = selectedCategory, item.category != cat { return false }
            if onlyPureSafe && item.safety != .safeCache { return false }
            if !searchText.isEmpty {
                let q = searchText.lowercased()
                let hit = item.title.lowercased().contains(q)
                    || (item.path?.lowercased().contains(q) ?? false)
                if !hit { return false }
            }
            return true
        }
    }

    private var filteredTotalBytes: Int64 {
        filteredItems.reduce(0) { $0 + $1.physicalBytes }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Controls Bar
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("Güvenli Önbellek Merkezi", "Safe Cache Center"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                        Text(L("Ayarlara, oturumlara, projelere ve veritabanlarına dokunmadan yalnızca yeniden üretilen cache dosyalarını seçin.", "Select only regenerable cache files without touching settings, logins, projects, or databases."))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.56))
                    }
                    Spacer()

                    Button {
                        coordinator.stageAllPureSafeCaches(skipRunning: true)
                    } label: {
                        Label(L("Tüm Saf Cache'leri Sepete Ekle", "Stage All Safe Caches"), systemImage: "checkmark.shield.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7.5)
                            .background(Capsule().fill(ArinTheme.emerald))
                    }
                    .buttonStyle(.plain)

                    if !coordinator.basket.isEmpty {
                        Button {
                            showBasketSheet = true
                        } label: {
                            Text("\(L("Sepeti İncele", "Review Basket")) (\(coordinator.basket.count))")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7.5)
                                .background(Capsule().fill(Color.white.opacity(0.14)))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    // Category pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            categoryPill(nil, title: L("Tümü", "All"), count: coordinator.cacheItems.count)
                            ForEach(CacheCategory.allCases) { cat in
                                let cnt = coordinator.cacheItems.filter { $0.category == cat }.count
                                if cnt > 0 {
                                    categoryPill(cat, title: cat.title, count: cnt)
                                }
                            }
                        }
                    }

                    Spacer(minLength: 8)

                    Toggle(L("Yalnızca Saf Cache", "Pure Cache Only"), isOn: $onlyPureSafe)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.system(size: 11))

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.45))
                        TextField(L("Ara...", "Filter..."), text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .frame(width: 165)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    )
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)

            Divider().overlay(Color.white.opacity(0.07))

            // List
            ScrollView {
                VStack(spacing: 8) {
                    if coordinator.isScanning && coordinator.cacheItems.isEmpty {
                        ScanningBanner(message: L("Önbellekler ölçülüyor...", "Measuring caches..."))
                    } else if filteredItems.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(ArinTheme.emerald)
                            Text(L("Bu filtrede önbellek bulunamadı.", "No caches match this filter."))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.75))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                    } else {
                        HStack {
                            Text("\(filteredItems.count) \(L("öğe", "items")) · \(L("Toplam", "Total")): \(ByteFormat.string(filteredTotalBytes))")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.55))
                            Spacer()
                            Text(L("Varsayılan silme: Çöp Kutusuna Taşı (geri alınabilir)", "Default action: Move to Trash (undoable)"))
                                .font(.system(size: 10.5))
                                .foregroundStyle(ArinTheme.emerald.opacity(0.85))
                        }
                        .padding(.bottom, 4)

                        ForEach(filteredItems) { item in
                            cacheRow(item)
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
            }
        }
    }

    private func categoryPill(_ cat: CacheCategory?, title: String, count: Int) -> some View {
        let active = (selectedCategory == cat)
        return Button {
            withAnimation(.easeOut(duration: 0.15)) {
                selectedCategory = cat
            }
        } label: {
            HStack(spacing: 5) {
                if let cat {
                    Image(systemName: cat.icon)
                        .font(.system(size: 10))
                }
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                Text("\(count)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(active ? .black.opacity(0.7) : .white.opacity(0.45))
            }
            .foregroundStyle(active ? .black : .white.opacity(0.78))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(active ? Color.white : Color.white.opacity(0.07))
            )
        }
        .buttonStyle(.plain)
    }

    private func cacheRow(_ item: CleanableItem) -> some View {
        let basketItem = coordinator.basketItem(from: item)
        let staged = coordinator.isInBasket(basketItem.id)

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(item.category.accentColor.opacity(0.15))
                    .frame(width: 34, height: 34)
                Image(systemName: item.category.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(item.category.accentColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(item.title)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(.white)
                    SafetyBadge(tier: item.safety, compact: true)
                    if basketItem.requiresAdmin {
                        AdminAuthBadge()
                    }
                    if item.isAppRunning, let proc = item.guardProcessName {
                        RunningWarningBadge(appName: proc)
                    }
                }
                Text(item.subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.58))
                    .lineLimit(1)
                if let p = item.path {
                    Text("\(ByteFormat.shortPath(p))  ·  \(item.fileCount) \(L("dosya", "files"))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.38))
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else if let cli = item.cliAction {
                    Text("CLI: \(cli)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(ArinTheme.turkuaz.opacity(0.75))
                }
            }

            Spacer()

            SizePill(bytes: item.physicalBytes, color: item.safety.color)

            if let p = item.path {
                RevealFinderButton(path: p)
            }

            BasketToggleButton(isStaged: staged) {
                coordinator.toggleBasketItem(basketItem)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(staged ? ArinTheme.emerald.opacity(0.08) : ArinTheme.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(staged ? ArinTheme.emerald.opacity(0.45) : ArinTheme.cardStroke, lineWidth: staged ? 1.2 : 1)
                )
        )
    }
}
