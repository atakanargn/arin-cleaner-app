import SwiftUI
import AppKit

struct DevProjectsView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    /// false = toolchains and Docker, true = project build folders
    let showsProjects: Bool

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if showsProjects {
                    projectArtifactsSection
                } else {
                    toolchainsList
                    dockerPanel
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
        }
    }

    // MARK: - Docker / OrbStack Panel

    private var dockerPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "shippingbox.fill")
                        .foregroundStyle(ArinTheme.turkuaz)
                    Text(coordinator.dockerStatus.runtimeName)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(ArinTheme.ink)
                    Circle()
                        .fill(coordinator.dockerStatus.isRunning ? ArinTheme.emerald : .gray)
                        .frame(width: 7, height: 7)
                    Text(coordinator.dockerStatus.isRunning ? L("Aktif", "Running") : L("Çalışmıyor", "Inactive"))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(ArinTheme.ink.opacity(0.55))
                }
                Spacer()

                if coordinator.dockerStatus.isRunning {
                    Button {
                        coordinator.addToBasketIfMissing(BasketItem(
                            id: "docker_builder_prune",
                            title: "Docker · Build Cache Prune",
                            path: nil,
                            cliAction: "docker_builder_prune",
                            sourceLabelTR: "Docker CLI",
                            sourceLabelEN: "Docker CLI",
                            safety: .safeCache,
                            physicalBytes: 0,
                            guardProcessName: nil,
                            cleanDirectoryContentsOnly: false,
                            requiresAdmin: false
                        ))
                    } label: {
                        Text(L("Build Cache'i Sepete Ekle", "Stage Build Cache Prune"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ArinTheme.onAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(ArinTheme.turkuaz))
                    }
                    .buttonStyle(.plain)

                    Button {
                        let imgRow = coordinator.dockerStatus.rows.first(where: { $0.type == "Images" })
                        let bytes = imgRow.map { CacheCatalogEngine.parseHumanDockerBytes($0.reclaimableText) } ?? 0
                        coordinator.addToBasketIfMissing(BasketItem(
                            id: "docker_image_prune_all",
                            title: L("Docker · Kullanılmayan İmajları Temizle", "Docker · Prune Unused Images"),
                            path: nil,
                            cliAction: "docker_image_prune_all",
                            sourceLabelTR: "Docker CLI",
                            sourceLabelEN: "Docker CLI",
                            safety: .rebuildable,
                            physicalBytes: bytes,
                            guardProcessName: nil,
                            cleanDirectoryContentsOnly: false,
                            requiresAdmin: false
                        ))
                    } label: {
                        Text(L("Kullanılmayan İmajları Sepete Ekle", "Stage Unused Images"))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ArinTheme.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(ArinTheme.ink.opacity(0.11)))
                    }
                    .buttonStyle(.plain)
                }
            }

            if coordinator.dockerStatus.rows.isEmpty {
                Text(L("Docker/OrbStack çalışmıyor veya veri alınamadı (Volume ve DB'ler her zaman korunur).", "Docker/OrbStack is inactive (Volumes & DBs are always protected)."))
                    .font(.system(size: 11))
                    .foregroundStyle(ArinTheme.ink.opacity(0.5))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(coordinator.dockerStatus.rows) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.type)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(ArinTheme.ink.opacity(0.65))
                            Text(row.sizeText)
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .foregroundStyle(ArinTheme.ink)
                            Text("\(row.total) \(L("toplam", "total")) · \(row.active) \(L("aktif", "active"))")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(ArinTheme.ink.opacity(0.45))
                            Text("\(L("Geri kazanılabilir", "Reclaimable")): \(row.reclaimableText)")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(row.type == "Local Volumes" ? ArinTheme.gold : ArinTheme.emerald)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(ArinTheme.ink.opacity(0.04)))
                    }
                }
            }
        }
        .glassCard()
    }

    // MARK: - Toolchains

    private var toolchainsList: some View {
        VStack(spacing: 5) {
            ForEach(coordinator.toolchains) { tc in
                let basketItem = coordinator.basketItem(from: tc)
                ItemRow(
                    title: tc.name, icon: tc.icon, tint: tc.safety.color,
                    path: tc.path, detail: tc.note,
                    bytes: tc.physicalBytes, isPartial: tc.isPartial,
                    isStaged: coordinator.isInBasket(basketItem.id),
                    canStage: basketItem.cliAction != nil || (tc.safety != .systemProtected && coordinator.canStage(tc.path)),
                    onToggle: { coordinator.toggleBasketItem(basketItem) }
                ) {
                    SafetyBadge(tier: tc.safety, compact: true)
                    if basketItem.requiresAdmin { AdminAuthBadge() }
                }
                .contextMenu {
                    if let hint = tc.cliHint {
                        Button(L("Komutu Kopyala: \(hint)", "Copy Command: \(hint)")) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(hint, forType: .string)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Project Build Artifacts

    private var projectArtifactsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Roots management bar
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L("Taranan Proje Kök Klasörleri", "Scanned Project Root Folders"))
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(ArinTheme.ink)
                    Spacer()
                    Button {
                        coordinator.addProjectScanRoot()
                    } label: {
                        Label(L("Klasör Ekle", "Add Folder"), systemImage: "folder.badge.plus")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ArinTheme.onAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(ArinTheme.turkuaz))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 6) {
                    ForEach(coordinator.projectScanRoots, id: \.self) { root in
                        HStack(spacing: 5) {
                            Image(systemName: "folder.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(ArinTheme.turkuaz)
                            Text(ByteFormat.shortPath(root))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(ArinTheme.ink.opacity(0.85))
                            Button {
                                coordinator.removeProjectScanRoot(root)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(ArinTheme.ink.opacity(0.45))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(ArinTheme.ink.opacity(0.08)))
                    }
                }
            }
            .glassCard()

            // Artifact rows
            HStack {
                Text("\(coordinator.projectArtifacts.count) \(L("build/bağımlılık klasörü", "build/dependency folders")) · \(ByteFormat.string(coordinator.totalProjectArtifactBytes))")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.6))
                Spacer()
                Text(L("Git tarafından takip edilen klasörler otomatik engellenir", "Git-tracked directories are protected"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(ArinTheme.turkuaz.opacity(0.8))
            }

            if coordinator.projectArtifacts.isEmpty && !coordinator.isScanning {
                EmptyNote(text: coordinator.hasFullDiskAccess
                    ? L("Build klasörü bulunamadı.", "No build folders found.")
                    : L("Masaüstü ve Belgeler için Tam Disk Erişimi verin ya da proje klasörünüzü ekleyin.", "Grant Full Disk Access for Desktop and Documents, or add your project folder."))
            }
            VStack(spacing: 5) {
                ForEach(coordinator.projectArtifacts) { art in
                    let basketItem = coordinator.basketItem(from: art)
                    ItemRow(
                        title: art.projectName, icon: "shippingbox", tint: ArinTheme.turkuaz,
                        path: art.path, bytes: art.physicalBytes, isPartial: art.isPartial,
                        isStaged: coordinator.isInBasket(basketItem.id),
                        canStage: !art.isGitTracked && coordinator.canStage(art.path),
                        onToggle: { coordinator.toggleBasketItem(basketItem) }
                    ) {
                        Tag(text: art.artifactName, color: ArinTheme.turkuaz)
                        if art.isGitTracked {
                            Tag(text: L("Git takipli", "Git tracked"), color: ArinTheme.coral)
                        } else if art.daysSinceModified >= 14 {
                            Tag(text: L("\(art.daysSinceModified) gündür pasif", "Idle \(art.daysSinceModified)d"), color: ArinTheme.gold)
                        }
                    }
                }
            }
        }
    }
}
