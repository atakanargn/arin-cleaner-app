import SwiftUI
import AppKit

struct OrphansView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    @State private var selectedSection: Int
    @State private var minLargeMB: Int = 100

    init(initialSection: Int = 0) {
        _selectedSection = State(initialValue: initialSection)
    }

    private var filteredLargeFiles: [LargeFileItem] {
        let minB = Int64(minLargeMB) * 1_000_000
        return coordinator.largeFiles.filter { $0.physicalBytes >= minB }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Kaldırılmış Uygulama Artıkları, Büyük Dosyalar & Sistem Uyarıları", "Orphaned Leftovers, Large Files & System Advisories"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                    Text(L("Kurulu olmayan uygulamalardan kalan dev dosyalar ve sparse disk imajları gerçek fiziksel boyutlarıyla gösterilir.", "Orphaned data from uninstalled apps and sparse disk images shown with true physical block sizes."))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()

                HStack(spacing: 2) {
                    subTab(0, L("Artıklar", "Orphans"), count: coordinator.orphans.count)
                    subTab(1, L("Büyük Dosyalar", "Large Files"), count: filteredLargeFiles.count)
                    subTab(2, L("Sistem Uyarıları", "System Advisories"), count: coordinator.advisories.count)
                }
                .padding(3)
                .background(Capsule().fill(Color.white.opacity(0.07)))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)

            Divider().overlay(Color.white.opacity(0.07))

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if selectedSection == 0 {
                        orphansList
                    } else if selectedSection == 1 {
                        largeFilesList
                    } else {
                        advisoriesList
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
            }
        }
    }

    private func subTab(_ idx: Int, _ title: String, count: Int) -> some View {
        let active = (selectedSection == idx)
        return Button {
            withAnimation(.easeOut(duration: 0.16)) { selectedSection = idx }
        } label: {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                Text("\(count)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(active ? .black.opacity(0.7) : .white.opacity(0.45))
            }
            .foregroundStyle(active ? .black : .white.opacity(0.72))
            .padding(.horizontal, 10)
            .padding(.vertical, 5.5)
            .background(Capsule().fill(active ? Color.white : Color.clear))
        }
        .buttonStyle(.plain)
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
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.bottom, 4)

            if coordinator.orphans.isEmpty {
                Text(L("Kaldırılmış uygulama artığı bulunamadı.", "No uninstalled app leftovers detected."))
                    .font(.system(size: 12.5))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.vertical, 24)
            } else {
                ForEach(coordinator.orphans) { orphan in
                    let basketItem = coordinator.basketItem(from: orphan)
                    let staged = coordinator.isInBasket(basketItem.id)

                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(ArinTheme.gold.opacity(0.15))
                                .frame(width: 34, height: 34)
                            Image(systemName: orphan.requiresAdmin ? "lock.fill" : "tray.and.arrow.up.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(ArinTheme.gold)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 7) {
                                Text(orphan.appName)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(.white)
                                Text(orphan.locationTag)
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(ArinTheme.gold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(ArinTheme.gold.opacity(0.15)))
                                if orphan.requiresAdmin {
                                    AdminAuthBadge()
                                }
                                if orphan.isSparse {
                                    Text("Sparse (\(L("mantıksal", "logical")) \(ByteFormat.compact(orphan.logicalBytes)))")
                                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(ArinTheme.turkuaz)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(ArinTheme.turkuaz.opacity(0.14)))
                                }
                            }
                            Text(orphan.reason)
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.62))
                            Text(ByteFormat.shortPath(orphan.path))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.4))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        Spacer()

                        SizePill(bytes: orphan.physicalBytes, color: ArinTheme.gold)
                        RevealFinderButton(path: orphan.path)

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
                                    .stroke(staged ? ArinTheme.emerald.opacity(0.45) : ArinTheme.cardStroke, lineWidth: 1)
                            )
                    )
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
                    .foregroundStyle(.white.opacity(0.65))
                ForEach([100, 250, 500, 1000], id: \.self) { mb in
                    Button {
                        minLargeMB = mb
                    } label: {
                        Text(mb >= 1000 ? "1 GB+" : "\(mb) MB+")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(minLargeMB == mb ? .black : .white.opacity(0.7))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(minLargeMB == mb ? Color.white : Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("\(filteredLargeFiles.count) \(L("dosya", "files"))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.bottom, 4)

            ForEach(filteredLargeFiles) { file in
                let basketItem = coordinator.basketItem(from: file)
                let staged = coordinator.isInBasket(basketItem.id)
                let canStage = SafetyGuard.validatePathForDeletion(file.path).allowed

                HStack(spacing: 12) {
                    Image(systemName: "doc.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(ArinTheme.coral)
                        .frame(width: 26)

                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text(file.name)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(file.category)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.65))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.white.opacity(0.08)))
                            if file.isSparse {
                                Text("Sparse · \(ByteFormat.compact(file.logicalBytes))")
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(ArinTheme.turkuaz)
                            }
                        }
                        Text(ByteFormat.shortPath(file.path))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.4))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer()

                    SizePill(bytes: file.physicalBytes, color: ArinTheme.coral)
                    RevealFinderButton(path: file.path)
                    BasketToggleButton(isStaged: staged, disabled: !canStage) {
                        coordinator.toggleBasketItem(basketItem)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(staged ? ArinTheme.emerald.opacity(0.08) : ArinTheme.cardFill)
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(staged ? ArinTheme.emerald.opacity(0.45) : ArinTheme.cardStroke, lineWidth: 1))
                )
            }
        }
    }

    // MARK: - System Advisories

    private var advisoriesList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Aşağıdaki sistem öğeleri resmi Apple araçları (simctl, log erase, tmutil) veya tek seferlik macOS yönetici izni (Touch ID / şifre) ile doğrudan uygulama üzerinden temizlenebilir.", "System items below can be cleaned directly inside Arın using official Apple tools (simctl, log erase, tmutil) and a single native macOS Administrator (Touch ID / password) prompt."))
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.62))
                .padding(.bottom, 4)

            ForEach(coordinator.advisories) { adv in
                let basketItem = coordinator.basketItem(from: adv)
                let staged = coordinator.isInBasket(basketItem.id)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(ArinTheme.coral)
                        Text(adv.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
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
                        .foregroundStyle(.white.opacity(0.75))

                    Text(adv.guidance)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))

                    HStack(spacing: 8) {
                        Text(adv.path)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.4))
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
                                    .foregroundStyle(.white.opacity(0.72))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white.opacity(0.08)))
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
