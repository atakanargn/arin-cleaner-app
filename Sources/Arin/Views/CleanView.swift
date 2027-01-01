import SwiftUI

enum CleanSection: String, CaseIterable, Identifiable {
    case cache, orphans, projects, developer, largeFiles, system

    var id: String { rawValue }

    @MainActor
    var title: String {
        switch self {
        case .cache: return L("Önbellek", "Caches")
        case .orphans: return L("Artıklar", "Orphans")
        case .projects: return L("Projeler", "Projects")
        case .developer: return L("Geliştirici", "Developer")
        case .largeFiles: return L("Büyük Dosyalar", "Large Files")
        case .system: return L("Sistem", "System")
        }
    }
}

/// Everything that can be cleaned, one section at a time.
struct CleanView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager
    @Binding var section: CleanSection

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 2) {
                ForEach(CleanSection.allCases) { item in
                    let active = section == item
                    Button { section = item } label: {
                        HStack(spacing: 5) {
                            Text(item.title).font(.system(size: 11.5, weight: .semibold))
                            if let size = bytes(for: item) {
                                Text(ByteFormat.compact(size))
                                    .font(.system(size: 10, design: .monospaced))
                                    .opacity(0.65)
                            }
                        }
                        .foregroundStyle(active ? ArinTheme.canvas : ArinTheme.ink.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(active ? ArinTheme.ink : Color.clear))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(ArinTheme.ink.opacity(0.06)))
            .padding(.horizontal, 22)
            .padding(.vertical, 12)

            switch section {
            case .cache: SafeCacheView()
            case .orphans: OrphansView(section: 0)
            case .projects: DevProjectsView(showsProjects: true)
            case .developer: DevProjectsView(showsProjects: false)
            case .largeFiles: OrphansView(section: 1)
            case .system: OrphansView(section: 2)
            }
        }
    }

    private func bytes(for section: CleanSection) -> Int64? {
        let value: Int64
        switch section {
        case .cache: value = coordinator.allCacheReclaimableBytes
        case .orphans: value = coordinator.totalOrphanBytes
        case .projects: value = coordinator.totalProjectArtifactBytes
        case .system: value = coordinator.advisories.reduce(0) { $0 + $1.physicalBytes }
        case .developer, .largeFiles: return nil
        }
        return value > 0 ? value : nil
    }
}
