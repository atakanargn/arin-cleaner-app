import SwiftUI

struct DiskMapView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager

    enum MapVisualStyle: String, CaseIterable, Identifiable {
        case treemap
        case sunburst

        var id: String { rawValue }
        @MainActor
        var title: String {
            switch self {
            case .treemap: return "Treemap"
            case .sunburst: return "Sunburst"
            }
        }
        var icon: String {
            switch self {
            case .treemap: return "square.grid.3x2.fill"
            case .sunburst: return "sun.max.fill"
            }
        }
    }

    @State private var visualStyle: MapVisualStyle
    @State private var hoveredNode: DiskNode? = nil
    @State private var selectedNode: DiskNode? = nil

    init(initialVisualStyle: MapVisualStyle = .treemap) {
        _visualStyle = State(initialValue: initialVisualStyle)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Preset Root Selector + Chart Mode Switcher
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(coordinator.diskMapPresets) { preset in
                            let active = coordinator.selectedDiskMapPresetID == preset.id
                            Button {
                                selectedNode = nil
                                hoveredNode = nil
                                coordinator.scanDiskMap(path: preset.path, presetID: preset.id)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: preset.icon)
                                        .font(.system(size: 10.5))
                                    Text(preset.title)
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(active ? ArinTheme.canvas : ArinTheme.ink.opacity(0.76))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(active ? ArinTheme.ink : ArinTheme.ink.opacity(0.07)))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            selectedNode = nil
                            hoveredNode = nil
                            coordinator.chooseCustomDiskMapFolder()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "folder.badge.plus")
                                    .font(.system(size: 10.5))
                                Text(coordinator.diskMapCustomPath.map { ($0 as NSString).lastPathComponent } ?? L("Klasör Seç...", "Pick Folder..."))
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(coordinator.selectedDiskMapPresetID == "custom" ? ArinTheme.onAccent : ArinTheme.turkuaz)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(coordinator.selectedDiskMapPresetID == "custom" ? ArinTheme.turkuaz : ArinTheme.turkuaz.opacity(0.13))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 8)

                // Treemap / Sunburst toggle
                HStack(spacing: 2) {
                    ForEach(MapVisualStyle.allCases) { style in
                        let active = (visualStyle == style)
                        Button {
                            withAnimation(.easeOut(duration: 0.18)) {
                                visualStyle = style
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: style.icon)
                                    .font(.system(size: 10.5))
                                Text(style.title)
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(active ? ArinTheme.canvas : ArinTheme.ink.opacity(0.65))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Capsule().fill(active ? ArinTheme.ink : Color.clear))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Capsule().fill(ArinTheme.ink.opacity(0.07)))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 11)

            // Breadcrumb bar
            if !coordinator.diskMapNavigationStack.isEmpty {
                HStack(spacing: 6) {
                    if coordinator.diskMapNavigationStack.count > 1 {
                        Button {
                            selectedNode = nil
                            hoveredNode = nil
                            coordinator.navigateDiskMap(toIndex: coordinator.diskMapNavigationStack.count - 2)
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(ArinTheme.ink)
                                .frame(width: 24, height: 22)
                                .background(RoundedRectangle(cornerRadius: 6).fill(ArinTheme.ink.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(Array(coordinator.diskMapNavigationStack.enumerated()), id: \.offset) { idx, node in
                                if idx > 0 {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(ArinTheme.ink.opacity(0.35))
                                }
                                Button {
                                    selectedNode = nil
                                    hoveredNode = nil
                                    coordinator.navigateDiskMap(toIndex: idx)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(node.name)
                                            .font(.system(size: 11, weight: idx == coordinator.diskMapNavigationStack.count - 1 ? .bold : .medium))
                                        Text(ByteFormat.compact(node.physicalBytes))
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(ArinTheme.turkuaz)
                                    }
                                    .foregroundStyle(idx == coordinator.diskMapNavigationStack.count - 1 ? ArinTheme.ink : ArinTheme.ink.opacity(0.6))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(ArinTheme.ink.opacity(idx == coordinator.diskMapNavigationStack.count - 1 ? 0.1 : 0.04)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Spacer()

                    if coordinator.isScanningDiskMap {
                        ProgressView().controlSize(.mini).tint(ArinTheme.turkuaz)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 8)
            }

            Divider().overlay(ArinTheme.ink.opacity(0.07))

            // Main Split: Visual Canvas + Right Inspector List
            HStack(spacing: 0) {
                // Left: Interactive Chart Canvas
                ZStack {
                    if let current = coordinator.currentDiskMapNode {
                        if current.children.isEmpty && !coordinator.isScanningDiskMap {
                            VStack(spacing: 8) {
                                Image(systemName: current.isProtected ? "lock.shield.fill" : "folder")
                                    .font(.system(size: 30))
                                    .foregroundStyle(current.isProtected ? .orange : ArinTheme.ink.opacity(0.4))
                                Text(current.isProtected
                                    ? L("Bu dizin macOS TCC koruması altında. Tam Disk Erişimi vererek tarayabilirsiniz.", "This directory is TCC-protected. Grant Full Disk Access to scan it.")
                                    : L("Bu klasör boş veya yalnızca küçük dosyalar içeriyor.", "This folder is empty or contains only tiny files."))
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(ArinTheme.ink.opacity(0.6))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)
                            }
                        } else {
                            VStack(spacing: 10) {
                                Group {
                                    if visualStyle == .treemap {
                                        SquarifiedTreemapCanvas(
                                            parentNode: current,
                                            hoveredNode: $hoveredNode,
                                            selectedNode: $selectedNode,
                                            onDrillDown: { node in
                                                hoveredNode = nil
                                                selectedNode = nil
                                                coordinator.drillDownDiskMap(into: node)
                                            }
                                        )
                                    } else {
                                        SunburstCanvas(
                                            rootNode: current,
                                            hoveredNode: $hoveredNode,
                                            selectedNode: $selectedNode,
                                            onDrillDown: { node in
                                                hoveredNode = nil
                                                selectedNode = nil
                                                coordinator.drillDownDiskMap(into: node)
                                            }
                                        )
                                    }
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)

                                // Hover / Selection HUD strip below chart
                                hudBar(for: hoveredNode ?? selectedNode ?? current, parentBytes: max(1, current.physicalBytes))
                            }
                            .padding(14)
                        }
                    } else {
                        VStack(spacing: 10) {
                            ProgressView().tint(ArinTheme.violet)
                            Text(L("Disk haritası oluşturuluyor...", "Building visual disk map..."))
                                .font(.system(size: 12.5))
                                .foregroundStyle(ArinTheme.ink.opacity(0.6))
                        }
                    }

                    if coordinator.isScanningDiskMap && coordinator.currentDiskMapNode != nil {
                        VStack {
                            Spacer()
                            ScanningBanner(message: L("Klasör taranıyor...", "Scanning directory..."))
                                .padding(14)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider().overlay(ArinTheme.ink.opacity(0.07))

                // Right: Sorted Children Inspector & Manual Staging List
                inspectorSidebar
                    .frame(width: 330)
                    .background(ArinTheme.sunken)
            }
        }
        .onAppear { coordinator.loadDiskMapIfNeeded() }
    }

    private func hudBar(for node: DiskNode, parentBytes: Int64) -> some View {
        let pct = min(100.0, (Double(node.physicalBytes) / Double(parentBytes)) * 100.0)
        return HStack(spacing: 10) {
            Image(systemName: node.isDirectory ? "folder.fill" : "doc.fill")
                .font(.system(size: 13))
                .foregroundStyle(ArinTheme.turkuaz)
            VStack(alignment: .leading, spacing: 1) {
                Text(node.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ArinTheme.ink)
                    .lineLimit(1)
                Text(node.isAggregateOther ? L("Küçük öğelerin toplamı", "Sum of smaller items") : ByteFormat.shortPath(node.path))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(ArinTheme.ink.opacity(0.45))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            Text(String(format: "%.1f%% · %d %@", pct, node.fileCount, L("dosya", "files")))
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(ArinTheme.ink.opacity(0.55))
            SizePill(bytes: node.physicalBytes, color: ArinTheme.turkuaz, isPartial: node.isPartial)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(ArinTheme.ink.opacity(0.055))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(ArinTheme.ink.opacity(0.09), lineWidth: 1))
        )
    }

    private var inspectorSidebar: some View {
        VStack(spacing: 0) {
            if let current = coordinator.currentDiskMapNode {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(current.name)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(ArinTheme.ink)
                            .lineLimit(1)
                        Text("\(current.children.count) \(L("öğe", "entries")) · \(ByteFormat.string(current.physicalBytes))")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(ArinTheme.turkuaz)
                    }
                    Spacer()
                    RevealFinderButton(path: current.path)
                    Button {
                        SafetyGuard.openInTerminal(current.path)
                    } label: {
                        Image(systemName: "terminal")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ArinTheme.ink.opacity(0.65))
                            .frame(width: 26, height: 26)
                            .background(RoundedRectangle(cornerRadius: 7).fill(ArinTheme.ink.opacity(0.07)))
                    }
                    .buttonStyle(.plain)
                    .help(L("Terminal'de Aç", "Open in Terminal"))
                }
                .padding(12)

                Divider().overlay(ArinTheme.ink.opacity(0.07))

                ScrollView {
                    LazyVStack(spacing: 5) {
                        let maxChild = max(Int64(1), current.children.first?.physicalBytes ?? 1)
                        ForEach(Array(current.children.enumerated()), id: \.element.id) { idx, child in
                            let color = ArinTheme.colorForIndex(idx)
                            let isHighlighted = (hoveredNode?.id == child.id || selectedNode?.id == child.id)
                            let canStage = !child.isAggregateOther && !child.isProtected && coordinator.canStage(child.path)
                            let staged = coordinator.isInBasket(child.path)

                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 8) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(child.isProtected ? Color.orange : color)
                                        .frame(width: 9, height: 9)

                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(child.name)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(ArinTheme.ink)
                                            .lineLimit(1)
                                        if child.isProtected {
                                            Text(L("TCC Korumalı", "TCC Protected"))
                                                .font(.system(size: 9))
                                                .foregroundStyle(.orange)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedNode = child
                                        if child.isDirectory && !child.isAggregateOther && !child.isProtected {
                                            coordinator.drillDownDiskMap(into: child)
                                        }
                                    }

                                    Spacer()

                                    Text((child.isPartial ? "≥ " : "") + ByteFormat.string(child.physicalBytes))
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(ArinTheme.ink.opacity(0.9))

                                    if !child.isAggregateOther {
                                        Button {
                                            SafetyGuard.revealInFinder(child.path)
                                        } label: {
                                            Image(systemName: "folder")
                                                .font(.system(size: 10))
                                                .foregroundStyle(ArinTheme.ink.opacity(0.5))
                                        }
                                        .buttonStyle(.plain)

                                        if canStage {
                                            Button {
                                                coordinator.toggleBasketItem(coordinator.basketItem(from: child))
                                            } label: {
                                                Image(systemName: staged ? "checkmark.circle.fill" : "plus.circle")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(staged ? ArinTheme.emerald : ArinTheme.ink.opacity(0.55))
                                            }
                                            .buttonStyle(.plain)
                                            .help(staged ? L("Sepetten Çıkar", "Unstage") : L("Sepete Ekle", "Add to Basket"))
                                        }
                                    }
                                }

                                GeometryReader { g in
                                    let frac = min(1.0, Double(child.physicalBytes) / Double(maxChild))
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(ArinTheme.ink.opacity(0.05))
                                        Capsule().fill(color.opacity(0.75)).frame(width: max(2, CGFloat(frac) * g.size.width))
                                    }
                                }
                                .frame(height: 3)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isHighlighted ? ArinTheme.ink.opacity(0.11) : ArinTheme.ink.opacity(0.03))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .stroke(staged ? ArinTheme.emerald.opacity(0.5) : (isHighlighted ? color.opacity(0.6) : Color.clear), lineWidth: 1)
                                    )
                            )
                            .onHover { inside in
                                hoveredNode = inside ? child : (hoveredNode?.id == child.id ? nil : hoveredNode)
                            }
                        }
                    }
                    .padding(10)
                }
            }
        }
    }
}

// MARK: - Interactive Squarified Treemap Canvas

private struct TreemapTile: Identifiable {
    let id: String
    let node: DiskNode
    let rect: CGRect
    let color: Color
}

private struct SquarifiedTreemapCanvas: View {
    let parentNode: DiskNode
    @Binding var hoveredNode: DiskNode?
    @Binding var selectedNode: DiskNode?
    let onDrillDown: (DiskNode) -> Void

    var body: some View {
        GeometryReader { geo in
            let bounds = CGRect(origin: .zero, size: geo.size)
            let tiles = computeTiles(children: parentNode.children.filter { $0.physicalBytes > 0 }, in: bounds)

            Canvas { ctx, _ in
                for tile in tiles {
                    let inset = tile.rect.insetBy(dx: 2, dy: 2)
                    guard inset.width > 1 && inset.height > 1 else { continue }
                    let isHover = (hoveredNode?.id == tile.node.id)
                    let isSel = (selectedNode?.id == tile.node.id)
                    let r = min(8, min(inset.width, inset.height) * 0.22)
                    let path = Path(roundedRect: inset, cornerRadius: r, style: .continuous)

                    ctx.fill(
                        path,
                        with: .linearGradient(
                            Gradient(colors: [
                                tile.color.opacity(isHover ? 0.92 : 0.72),
                                tile.color.opacity(isHover ? 0.68 : 0.44)
                            ]),
                            startPoint: CGPoint(x: inset.minX, y: inset.minY),
                            endPoint: CGPoint(x: inset.maxX, y: inset.maxY)
                        )
                    )

                    ctx.stroke(
                        path,
                        with: .color(isHover || isSel ? ArinTheme.ink.opacity(0.95) : ArinTheme.sunken),
                        lineWidth: isHover || isSel ? 1.8 : 0.8
                    )

                    // Draw label when tile is wide & tall enough
                    if inset.width >= 68 && inset.height >= 36 {
                        let nameText = Text(tile.node.name)
                            .font(.system(size: min(12.5, max(9.5, inset.height * 0.16)), weight: .bold))
                            .foregroundColor(ArinTheme.ink)
                        let sizeText = Text(ByteFormat.compact(tile.node.physicalBytes))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(ArinTheme.ink.opacity(0.86))

                        let textRect = inset.insetBy(dx: 7, dy: 6)
                        ctx.draw(nameText, in: CGRect(x: textRect.minX, y: textRect.minY, width: textRect.width, height: 16))
                        if inset.height >= 48 {
                            ctx.draw(sizeText, in: CGRect(x: textRect.minX, y: textRect.minY + 17, width: textRect.width, height: 14))
                        }
                    }
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let pt):
                    if let hit = tiles.first(where: { $0.rect.contains(pt) }) {
                        if hoveredNode?.id != hit.node.id {
                            hoveredNode = hit.node
                        }
                    } else {
                        hoveredNode = nil
                    }
                case .ended:
                    hoveredNode = nil
                }
            }
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        if let hit = tiles.first(where: { $0.rect.contains(value.location) }) {
                            selectedNode = hit.node
                            if hit.node.isDirectory && !hit.node.isAggregateOther {
                                onDrillDown(hit.node)
                            }
                        }
                    }
            )
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(ArinTheme.sunken)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(ArinTheme.ink.opacity(0.08), lineWidth: 1))
        )
    }

    /// Recursive binary-balanced treemap layout (crisp aspect ratios, deterministic, O(N log N)).
    private func computeTiles(children: [DiskNode], in bounds: CGRect) -> [TreemapTile] {
        guard !children.isEmpty, bounds.width > 4, bounds.height > 4 else { return [] }
        let indexed = children.enumerated().map { ($0.offset, $0.element) }
        var out: [TreemapTile] = []
        layoutSlice(indexed, in: bounds, into: &out)
        return out
    }

    private func layoutSlice(_ items: [(Int, DiskNode)], in rect: CGRect, into out: inout [TreemapTile]) {
        guard !items.isEmpty else { return }
        if items.count == 1 {
            let (idx, node) = items[0]
            out.append(TreemapTile(id: node.id, node: node, rect: rect, color: ArinTheme.colorForIndex(idx)))
            return
        }

        let total = items.reduce(Double(0)) { $0 + Double(max(1, $1.1.physicalBytes)) }
        var splitIndex = 1
        var accum = Double(max(1, items[0].1.physicalBytes))
        let half = total * 0.5
        while splitIndex < items.count - 1 && accum < half {
            accum += Double(max(1, items[splitIndex].1.physicalBytes))
            splitIndex += 1
        }

        let leftItems = Array(items[0..<splitIndex])
        let rightItems = Array(items[splitIndex..<items.count])
        let leftFrac = CGFloat(accum / max(1, total))

        let rectA: CGRect
        let rectB: CGRect
        if rect.width >= rect.height {
            let wA = rect.width * leftFrac
            rectA = CGRect(x: rect.minX, y: rect.minY, width: wA, height: rect.height)
            rectB = CGRect(x: rect.minX + wA, y: rect.minY, width: rect.width - wA, height: rect.height)
        } else {
            let hA = rect.height * leftFrac
            rectA = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: hA)
            rectB = CGRect(x: rect.minX, y: rect.minY + hA, width: rect.width, height: rect.height - hA)
        }

        layoutSlice(leftItems, in: rectA, into: &out)
        layoutSlice(rightItems, in: rectB, into: &out)
    }
}

// MARK: - Interactive 2-Ring Sunburst Canvas (DaisyDisk style)

private struct SunburstArc: Identifiable {
    let id: String
    let node: DiskNode
    let ring: Int // 0 = inner, 1 = outer
    let startAngle: Double // radians
    let endAngle: Double
    let color: Color
}

private struct SunburstCanvas: View {
    let rootNode: DiskNode
    @Binding var hoveredNode: DiskNode?
    @Binding var selectedNode: DiskNode?
    let onDrillDown: (DiskNode) -> Void

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let innerR0 = size * 0.19
            let innerR1 = size * 0.34
            let outerR0 = size * 0.355
            let outerR1 = size * 0.465

            let arcs = buildArcs(root: rootNode)

            ZStack {
                Canvas { ctx, _ in
                    for arc in arcs {
                        let r0 = arc.ring == 0 ? innerR0 : outerR0
                        let r1 = arc.ring == 0 ? innerR1 : outerR1
                        let isHover = (hoveredNode?.id == arc.node.id)
                        let pad = min(0.012, (arc.endAngle - arc.startAngle) * 0.08)
                        let a0 = Angle(radians: arc.startAngle + pad)
                        let a1 = Angle(radians: arc.endAngle - pad)
                        guard a1.radians > a0.radians else { continue }

                        var p = Path()
                        p.addArc(center: center, radius: r1 + (isHover ? 5 : 0), startAngle: a0, endAngle: a1, clockwise: false)
                        p.addArc(center: center, radius: r0, startAngle: a1, endAngle: a0, clockwise: true)
                        p.closeSubpath()

                        ctx.fill(p, with: .color(arc.color.opacity(isHover ? 0.96 : (arc.ring == 0 ? 0.78 : 0.56))))
                        if isHover {
                            ctx.stroke(p, with: .color(ArinTheme.ink), lineWidth: 1.6)
                        }
                    }
                }
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let pt):
                        hoveredNode = hitTest(point: pt, center: center, innerR0: innerR0, innerR1: innerR1, outerR0: outerR0, outerR1: outerR1, arcs: arcs)
                    case .ended:
                        hoveredNode = nil
                    }
                }
                .gesture(
                    SpatialTapGesture()
                        .onEnded { val in
                            if let hit = hitTest(point: val.location, center: center, innerR0: innerR0, innerR1: innerR1, outerR0: outerR0, outerR1: outerR1, arcs: arcs) {
                                selectedNode = hit
                                if hit.isDirectory && !hit.isAggregateOther {
                                    onDrillDown(hit)
                                }
                            }
                        }
                )

                // Center readout disc
                let displayNode = hoveredNode ?? selectedNode ?? rootNode
                VStack(spacing: 2) {
                    Text(ByteFormat.string(displayNode.physicalBytes))
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(ArinTheme.ink)
                    Text(displayNode.name)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ArinTheme.ink.opacity(0.7))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: innerR0 * 1.65)
                }
                .allowsHitTesting(false)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(ArinTheme.sunken)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(ArinTheme.ink.opacity(0.08), lineWidth: 1))
        )
    }

    private func buildArcs(root: DiskNode) -> [SunburstArc] {
        let children = root.children.filter { $0.physicalBytes > 0 }
        let total = max(Double(1), children.reduce(0) { $0 + Double($1.physicalBytes) })
        var arcs: [SunburstArc] = []
        var cursor = -Double.pi / 2

        for (idx, child) in children.enumerated() {
            let sweep = (Double(child.physicalBytes) / total) * (.pi * 2)
            let start = cursor
            let end = cursor + sweep
            cursor = end
            guard sweep > 0.015 else { continue }
            let col = ArinTheme.colorForIndex(idx)
            arcs.append(SunburstArc(id: "r0:\(child.id)", node: child, ring: 0, startAngle: start, endAngle: end, color: col))

            // Outer ring for grandchildren
            let grand = child.children.filter { $0.physicalBytes > 0 }
            let gTotal = max(Double(1), grand.reduce(0) { $0 + Double($1.physicalBytes) })
            var gCursor = start
            for gChild in grand {
                let gSweep = (Double(gChild.physicalBytes) / gTotal) * sweep
                let gStart = gCursor
                let gEnd = gCursor + gSweep
                gCursor = gEnd
                guard gSweep > 0.015 else { continue }
                arcs.append(SunburstArc(id: "r1:\(gChild.id)", node: gChild, ring: 1, startAngle: gStart, endAngle: gEnd, color: col))
            }
        }
        return arcs
    }

    private func hitTest(point: CGPoint, center: CGPoint, innerR0: CGFloat, innerR1: CGFloat, outerR0: CGFloat, outerR1: CGFloat, arcs: [SunburstArc]) -> DiskNode? {
        let dx = Double(point.x - center.x)
        let dy = Double(point.y - center.y)
        let dist = CGFloat(hypot(dx, dy))
        let ring: Int
        if dist >= innerR0 && dist <= innerR1 {
            ring = 0
        } else if dist >= outerR0 && dist <= outerR1 + 6 {
            ring = 1
        } else {
            return nil
        }

        var angle = atan2(dy, dx)
        if angle < -Double.pi / 2 { angle += .pi * 2 }

        for arc in arcs where arc.ring == ring {
            if angle >= arc.startAngle && angle <= arc.endAngle {
                return arc.node
            }
        }
        return nil
    }
}
