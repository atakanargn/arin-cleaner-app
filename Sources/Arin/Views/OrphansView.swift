import SwiftUI
import AppKit

struct OrphansView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    /// 0 = orphans, 1 = large files, 2 = system
    let section: Int
    @State private var minLargeMB: Int = 100

    private var filteredLargeFiles: [LargeFileItem] {
        let minB = Int64(minLargeMB) * 1_000_000
        return coordinator.largeFiles.filter { $0.physicalBytes >= minB }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 5) {
                switch section {
                case 0: orphansList
                case 1: largeFilesList
                default: advisoriesList
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
        }
    }

    // MARK: - Orphans List

    private var orphansList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(coordinator.orphans.count) \(L("artık tespit edildi", "orphans found")) · \(L("Toplam", "Total")): \(ByteFormat.string(coordinator.totalOrphanBytes))")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ArinTheme.gold)
                Spacer()
                Text(L("Silmeden önce Finder'da doğrulamanız önerilir", "Verify in Finder before cleaning"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(ArinTheme.ink.opacity(0.5))
            }
            .padding(.bottom, 4)

            if coordinator.orphans.isEmpty {
                EmptyNote(text: L("Kaldırılmış uygulama artığı bulunamadı.", "No uninstalled app leftovers detected."))
            }
            ForEach(coordinator.orphans) { orphan in
                let basketItem = coordinator.basketItem(from: orphan)
                ItemRow(
                    title: orphan.appName, icon: "tray.and.arrow.up.fill", tint: ArinTheme.gold,
                    path: orphan.path, detail: orphan.reason,
                    bytes: orphan.physicalBytes, isPartial: orphan.isPartial,
                    isStaged: coordinator.isInBasket(basketItem.id),
                    canStage: coordinator.canStage(orphan.path),
                    onToggle: { coordinator.toggleBasketItem(basketItem) }
                ) {
                    Tag(text: orphan.locationTag, color: ArinTheme.gold)
                    if basketItem.requiresAdmin { AdminAuthBadge() }
                    if orphan.isSparse {
                        Tag(text: "Sparse · \(ByteFormat.compact(orphan.logicalBytes))", color: ArinTheme.turkuaz)
                    }
                }
            }
        }
    }

    // MARK: - Large Files List

    private var largeFilesList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L("Minimum Boyut:", "Minimum Size:"))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(ArinTheme.ink.opacity(0.65))
                ForEach([100, 250, 500, 1000], id: \.self) { mb in
                    Button {
                        minLargeMB = mb
                    } label: {
                        Text(mb >= 1000 ? "1 GB+" : "\(mb) MB+")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(minLargeMB == mb ? ArinTheme.canvas : ArinTheme.ink.opacity(0.7))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(minLargeMB == mb ? ArinTheme.ink : ArinTheme.ink.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("\(filteredLargeFiles.count) \(L("dosya", "files"))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.5))
            }
            .padding(.bottom, 4)

            if filteredLargeFiles.isEmpty {
                EmptyNote(text: coordinator.hasFullDiskAccess
                    ? L("Bu boyutta dosya yok.", "No files of this size.")
                    : L("Belgeler, Masaüstü ve İndirilenler için Tam Disk Erişimi gerekir.", "Documents, Desktop and Downloads need Full Disk Access."))
            }
            ForEach(filteredLargeFiles) { file in
                let basketItem = coordinator.basketItem(from: file)
                ItemRow(
                    title: file.name, icon: "doc.fill", tint: ArinTheme.coral,
                    path: file.path, bytes: file.physicalBytes,
                    isStaged: coordinator.isInBasket(basketItem.id),
                    canStage: coordinator.canStage(file.path),
                    onToggle: { coordinator.toggleBasketItem(basketItem) }
                ) {
                    Tag(text: file.category, color: ArinTheme.ink.opacity(0.7))
                    if file.isSparse {
                        Tag(text: "Sparse · \(ByteFormat.compact(file.logicalBytes))", color: ArinTheme.turkuaz)
                    }
                }
            }
        }
    }

    // MARK: - System Advisories

    private var advisoriesList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Aşağıdaki sistem öğeleri resmi Apple araçları (simctl, log erase, tmutil) veya tek seferlik macOS yönetici izni (Touch ID / şifre) ile doğrudan uygulama üzerinden temizlenebilir.", "System items below can be cleaned directly inside Arın using official Apple tools (simctl, log erase, tmutil) and a single native macOS Administrator (Touch ID / password) prompt."))
                .font(.system(size: 11.5))
                .foregroundStyle(ArinTheme.ink.opacity(0.62))
                .padding(.bottom, 4)

            if coordinator.advisories.isEmpty {
                EmptyNote(text: L("Temizlenecek sistem öğesi yok.", "No system items to clean."))
            }
            ForEach(coordinator.advisories) { adv in
                let basketItem = coordinator.basketItem(from: adv)
                let staged = coordinator.isInBasket(basketItem.id)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(ArinTheme.coral)
                        Text(adv.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(ArinTheme.ink)
                        Tag(text: L("Geri alınamaz", "Irreversible"), color: ArinTheme.coral)
                        if adv.requiresAdmin {
                            AdminAuthBadge()
                        }
                        Spacer()
                        if adv.physicalBytes > 0 {
                            SizePill(bytes: adv.physicalBytes, color: ArinTheme.coral)
                        }
                    }

                    Text(adv.explanation)
                        .font(.system(size: 11.5))
                        .foregroundStyle(ArinTheme.ink.opacity(0.75))

                    Text(adv.guidance)
                        .font(.system(size: 11))
                        .foregroundStyle(ArinTheme.ink.opacity(0.55))

                    HStack(spacing: 8) {
                        Text(adv.path)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(ArinTheme.ink.opacity(0.4))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        if let cmd = adv.terminalCommand {
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(cmd, forType: .string)
                            } label: {
                                Label(L("Komutu Kopyala", "Copy Command"), systemImage: "doc.on.doc")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(ArinTheme.ink.opacity(0.72))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(ArinTheme.ink.opacity(0.08)))
                            }
                            .buttonStyle(.plain)
                            .help(cmd)
                        }
                        if adv.cleanupActionID != nil {
                            BasketToggleButton(isStaged: staged) {
                                coordinator.toggleBasketItem(basketItem)
                            }
                        }
                    }
                }
                .glassCard(highlightBorder: staged ? ArinTheme.emerald.opacity(0.55) : ArinTheme.coral.opacity(0.28))
            }
        }
    }
}
