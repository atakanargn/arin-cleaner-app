import SwiftUI

struct SafeCacheView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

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
            VStack(spacing: 10) {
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
                            .foregroundStyle(ArinTheme.ink.opacity(0.45))
                        TextField(L("Ara...", "Filter..."), text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .frame(width: 140)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(ArinTheme.ink.opacity(0.06))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ArinTheme.ink.opacity(0.1), lineWidth: 1))
                    )
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 10)

            // List
            ScrollView {
                LazyVStack(spacing: 5) {
                    if coordinator.isScanning && coordinator.cacheItems.isEmpty {
                        ScanningBanner(message: L("Önbellekler ölçülüyor...", "Measuring caches..."))
                    } else if filteredItems.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(ArinTheme.emerald)
                            Text(L("Bu filtrede önbellek bulunamadı.", "No caches match this filter."))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(ArinTheme.ink.opacity(0.75))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                    } else {
                        HStack {
                            Text("\(filteredItems.count) \(L("öğe", "items")) · \(L("Toplam", "Total")): \(ByteFormat.string(filteredTotalBytes))")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ArinTheme.ink.opacity(0.55))
                            Spacer()
                            Button {
                                coordinator.stageAllPureSafeCaches(skipRunning: true)
                            } label: {
                                Label(L("Tüm Saf Cache'leri Ekle", "Stage All Safe Caches"), systemImage: "checkmark.shield.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(ArinTheme.emerald)
                            }
                            .buttonStyle(.plain)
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
                    .foregroundStyle(active ? ArinTheme.canvas.opacity(0.7) : ArinTheme.ink.opacity(0.45))
            }
            .foregroundStyle(active ? ArinTheme.canvas : ArinTheme.ink.opacity(0.78))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(active ? ArinTheme.ink : ArinTheme.ink.opacity(0.07))
            )
        }
        .buttonStyle(.plain)
    }

    private func cacheRow(_ item: CleanableItem) -> some View {
        let basketItem = coordinator.basketItem(from: item)
        let staged = coordinator.isInBasket(basketItem.id)

        return ItemRow(
            title: item.title, icon: item.category.icon, tint: item.safety.color,
            path: item.path,
            detail: "\(item.subtitle) · \(item.fileCount) \(L("dosya", "files"))",
            bytes: item.physicalBytes, isPartial: item.isPartial, isStaged: staged,
            onToggle: { coordinator.toggleBasketItem(basketItem) }
        ) {
            if item.safety != .safeCache { SafetyBadge(tier: item.safety, compact: true) }
            if basketItem.requiresAdmin { AdminAuthBadge() }
            if item.isAppRunning { Tag(text: L("Açık", "Running"), color: .orange) }
        }
    }
}
