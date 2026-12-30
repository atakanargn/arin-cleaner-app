import SwiftUI
import AppKit

struct DevProjectsView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    @State private var selectedSection: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            // Section Switcher Header
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Geliştirici Araçları & Proje Build Çıktıları", "Developer Toolchains & Project Build Artifacts"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                    Text(L("Xcode, Go, Flutter, Android, ESP-IDF, Homebrew, Docker ve proje klasörlerinizi manuel kontrolle yönetin.", "Inspect Xcode, Go, Flutter, Android, ESP-IDF, Homebrew, Docker, and project build folders manually."))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()

                HStack(spacing: 2) {
                    sectionTab(0, L("Toolchain & Docker", "Toolchains & Docker"), count: coordinator.toolchains.count)
                    sectionTab(1, L("Proje Build Çıktıları", "Project Builds"), count: coordinator.projectArtifacts.count)
                }
                .padding(3)
                .background(Capsule().fill(Color.white.opacity(0.07)))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)

            Divider().overlay(Color.white.opacity(0.07))

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if selectedSection == 0 {
                        dockerPanel
                        toolchainsGrid
                    } else {
                        projectArtifactsSection
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
            }
        }
    }

    private func sectionTab(_ idx: Int, _ title: String, count: Int) -> some View {
        let active = (selectedSection == idx)
        return Button {
            withAnimation(.easeOut(duration: 0.16)) { selectedSection = idx }
        } label: {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                Text("\(count)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(active ? .black.opacity(0.7) : .white.opacity(0.45))
            }
            .foregroundStyle(active ? .black : .white.opacity(0.72))
            .padding(.horizontal, 11)
            .padding(.vertical, 5.5)
            .background(Capsule().fill(active ? Color.white : Color.clear))
        }
        .buttonStyle(.plain)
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
                        .foregroundStyle(.white)
                    Circle()
                        .fill(coordinator.dockerStatus.isRunning ? ArinTheme.emerald : .gray)
                        .frame(width: 7, height: 7)
                    Text(coordinator.dockerStatus.isRunning ? L("Aktif", "Running") : L("Çalışmıyor", "Inactive"))
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.55))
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
                            .foregroundStyle(.black)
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
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(Color.white.opacity(0.11)))
                    }
                    .buttonStyle(.plain)
                }
            }

            if coordinator.dockerStatus.rows.isEmpty {
                Text(L("Docker/OrbStack çalışmıyor veya veri alınamadı (Volume ve DB'ler her zaman korunur).", "Docker/OrbStack is inactive (Volumes & DBs are always protected)."))
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.5))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(coordinator.dockerStatus.rows) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.type)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.65))
                            Text(row.sizeText)
                                .font(.system(size: 15, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                            Text("\(row.total) \(L("toplam", "total")) · \(row.active) \(L("aktif", "active"))")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.45))
                            Text("\(L("Geri kazanılabilir", "Reclaimable")): \(row.reclaimableText)")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(row.type == "Local Volumes" ? ArinTheme.gold : ArinTheme.emerald)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04)))
                    }
                }
            }
        }
        .glassCard()
    }

    // MARK: - Toolchains Grid

    private var toolchainsGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("SDK, Paket Yöneticileri ve Geliştirici Klasörleri", "SDKs, Package Managers & Developer Directories"))
                .font(.system(size: 13.5, weight: .bold))
                .foregroundStyle(.white)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(coordinator.toolchains) { tc in
                    let isSimRuntime = (tc.id == "tc.xcode.simrt")
                    let canStage = isSimRuntime || (tc.safety != .systemProtected && SafetyGuard.validatePathForDeletion(tc.path).allowed)
                    let basketKey = isSimRuntime ? "simctl_delete_all_runtimes" : tc.path
                    let staged = coordinator.isInBasket(basketKey)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 9) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(tc.accentColor.opacity(0.16))
                                    .frame(width: 30, height: 30)
                                Image(systemName: tc.icon)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(tc.accentColor)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(tc.name)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(tc.group)
                                    .font(.system(size: 10))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            Spacer()
                            SizePill(bytes: tc.physicalBytes, color: tc.accentColor)
                        }

                        Text(tc.note)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(2)

                        Text(ByteFormat.shortPath(tc.path))
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.38))
                            .lineLimit(1)
                            .truncationMode(.middle)

                        HStack(spacing: 7) {
                            SafetyBadge(tier: tc.safety, compact: true)
                            Spacer()
                            if let hint = tc.cliHint {
                                Button {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(hint, forType: .string)
                                } label: {
                                    Label(L("Komut Kopyala", "Copy CLI"), systemImage: "doc.on.doc")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.7))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Color.white.opacity(0.08)))
                                }
                                .buttonStyle(.plain)
                                .help(hint)
                            }
                            RevealFinderButton(path: tc.path)
                            if canStage {
                                BasketToggleButton(isStaged: staged) {
                                    if isSimRuntime {
                                        coordinator.toggleBasketItem(BasketItem(
                                            id: "simctl_delete_all_runtimes",
                                            title: tc.name,
                                            path: nil,
                                            cliAction: "simctl_delete_all_runtimes",
                                            sourceLabelTR: "Xcode / simctl",
                                            sourceLabelEN: "Xcode / simctl",
                                            safety: .rebuildable,
                                            physicalBytes: tc.physicalBytes,
                                            guardProcessName: "Simulator",
                                            cleanDirectoryContentsOnly: false,
                                            requiresAdmin: false
                                        ))
                                    } else {
                                        coordinator.toggleBasketItem(BasketItem(
                                            id: tc.path,
                                            title: tc.name,
                                            path: tc.path,
                                            cliAction: nil,
                                            sourceLabelTR: "Geliştirici",
                                            sourceLabelEN: "Developer",
                                            safety: tc.safety,
                                            physicalBytes: tc.physicalBytes,
                                            guardProcessName: nil,
                                            cleanDirectoryContentsOnly: false,
                                            requiresAdmin: SafetyGuard.requiresAdminPrivileges(for: tc.path)
                                        ))
                                    }
                                }
                            }
                        }
                    }
                    .glassCard(highlightBorder: staged ? ArinTheme.emerald.opacity(0.5) : nil)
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
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        coordinator.addProjectScanRoot()
                    } label: {
                        Label(L("Klasör Ekle", "Add Folder"), systemImage: "folder.badge.plus")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.black)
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
                                .foregroundStyle(.white.opacity(0.85))
                            Button {
                                coordinator.removeProjectScanRoot(root)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                }
            }
            .glassCard()

            // Artifact rows
            HStack {
                Text("\(coordinator.projectArtifacts.count) \(L("build/bağımlılık klasörü", "build/dependency folders")) · \(ByteFormat.string(coordinator.totalProjectArtifactBytes))")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text(L("Git tarafından takip edilen klasörler otomatik engellenir", "Git-tracked directories are protected"))
                    .font(.system(size: 10.5))
                    .foregroundStyle(ArinTheme.turkuaz.opacity(0.8))
            }

            ForEach(coordinator.projectArtifacts) { art in
                let basketItem = coordinator.basketItem(from: art)
                let staged = coordinator.isInBasket(basketItem.id)

                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(ArinTheme.turkuaz.opacity(0.14))
                            .frame(width: 32, height: 32)
                        Image(systemName: "shippingbox")
                            .font(.system(size: 13))
                            .foregroundStyle(ArinTheme.turkuaz)
                    }

                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text(art.projectName)
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(.white)
                            Text(art.artifactName)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(ArinTheme.turkuaz)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(ArinTheme.turkuaz.opacity(0.14)))

                            if art.isGitTracked {
                                Text(L("Git Takipli (Korumalı)", "Git Tracked (Protected)"))
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(.red)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.red.opacity(0.16)))
                            } else if art.daysSinceModified >= 14 {
                                Text(L("\(art.daysSinceModified) gündür pasif", "Idle \(art.daysSinceModified)d"))
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(ArinTheme.gold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(ArinTheme.gold.opacity(0.14)))
                            }
                        }
                        Text(ByteFormat.shortPath(art.path))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.42))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer()

                    SizePill(bytes: art.physicalBytes, color: art.isGitTracked ? .red : ArinTheme.turkuaz)
                    RevealFinderButton(path: art.path)
                    BasketToggleButton(isStaged: staged, disabled: art.isGitTracked) {
                        coordinator.toggleBasketItem(basketItem)
                    }
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(staged ? ArinTheme.emerald.opacity(0.08) : ArinTheme.cardFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(staged ? ArinTheme.emerald.opacity(0.45) : ArinTheme.cardStroke, lineWidth: 1)
                        )
                )
            }
        }
    }
}
