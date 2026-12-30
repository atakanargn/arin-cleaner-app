import SwiftUI

struct StagingBasketSheet: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @EnvironmentObject var lang: LanguageManager
    @Environment(\.dismiss) private var dismiss

    @State private var deletionMode: DeletionMode = .moveToTrash
    @State private var skipRunningApps: Bool = true
    @State private var confirmPermanentChecked: Bool = false

    private var hasNonCacheItems: Bool {
        coordinator.basket.contains { $0.safety == .userData || $0.safety == .orphan }
    }

    private var adminItemCount: Int {
        coordinator.basket.filter(\.requiresAdmin).count
    }

    private var actionButtonTitle: String {
        let size = ByteFormat.string(coordinator.basketTotalBytes)
        if deletionMode == .permanentDelete {
            return adminItemCount > 0
                ? L("Yönetici İzniyle Kalıcı Sil (\(size))", "Admin Permanent Delete (\(size))")
                : L("Kalıcı Sil (\(size))", "Delete Permanently (\(size))")
        }
        if adminItemCount > 0 && adminItemCount == coordinator.basket.count {
            return L("Yönetici İzniyle Temizle (\(size))", "Clean with Admin Auth (\(size))")
        }
        if adminItemCount > 0 {
            return L("Çöpe Taşı + Yönetici Temizliği (\(size))", "Trash + Admin Clean (\(size))")
        }
        return L("Çöp Kutusuna Taşı (\(size))", "Move to Trash (\(size))")
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Image(systemName: "trash.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(ArinTheme.emerald)
                        Text(L("Temizlik Sepeti · Ön Onay", "Clean Basket · Pre-Flight Review"))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Text("\(coordinator.basket.count) \(L("öğe", "items")) · \(L("Tahmini kazanç", "Estimated reclaim")): \(ByteFormat.string(coordinator.basketTotalBytes))")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(ArinTheme.emerald)
                }
                Spacer()

                if !coordinator.basket.isEmpty && !coordinator.isExecutingCleanup {
                    Button(L("Sepeti Boşalt", "Clear All")) {
                        coordinator.clearBasket()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .buttonStyle(.plain)
                .disabled(coordinator.isExecutingCleanup)
            }
            .padding(18)

            Divider().overlay(Color.white.opacity(0.08))

            // Staged items list
            if coordinator.basket.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(ArinTheme.emerald)
                    Text(L("Sepet şu anda boş.", "The Clean Basket is empty."))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                    if let summary = coordinator.lastCleanupSummary {
                        Text(summary)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(ArinTheme.emerald)
                    } else {
                        Text(L("Sekmelerden incelediğiniz önbellekleri, artıkları veya proje build'lerini sepete ekleyip buradan tek seferde güvenle temizleyebilirsiniz.", "Stage caches, orphans, or project builds from any tab to review and clean them safely here."))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.55))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 7) {
                        ForEach(coordinator.basket) { item in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(item.title)
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                        SafetyBadge(tier: item.safety, compact: true)
                                        if item.requiresAdmin {
                                            AdminAuthBadge()
                                        }
                                        Text(item.sourceLabel)
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(.white.opacity(0.48))
                                    }
                                    if let p = item.path {
                                        Text(ByteFormat.shortPath(p))
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(.white.opacity(0.42))
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    } else if let cli = item.cliAction {
                                        Text("CLI: \(cli)")
                                            .font(.system(size: 9.5, design: .monospaced))
                                            .foregroundStyle(ArinTheme.turkuaz)
                                    }
                                }
                                Spacer()
                                SizePill(bytes: item.physicalBytes, color: item.safety.color)
                                if let p = item.path {
                                    RevealFinderButton(path: p)
                                }
                                Button {
                                    coordinator.removeFromBasket(id: item.id)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white.opacity(0.42))
                                }
                                .buttonStyle(.plain)
                                .disabled(coordinator.isExecutingCleanup)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.white.opacity(0.045))
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.white.opacity(0.07), lineWidth: 1))
                            )
                        }
                    }
                    .padding(16)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            // Execution Controls Footer
            VStack(alignment: .leading, spacing: 10) {
                if coordinator.isExecutingCleanup {
                    HStack(spacing: 10) {
                        ProgressView().controlSize(.small).tint(ArinTheme.emerald)
                        Text(coordinator.cleanupProgressText)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .padding(.vertical, 6)
                } else if !coordinator.basket.isEmpty {
                    HStack(spacing: 14) {
                        Picker(L("Temizlik Modu", "Cleanup Mode"), selection: $deletionMode) {
                            ForEach(DeletionMode.allCases) { m in
                                Text(m.title).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: deletionMode) { _ in
                            confirmPermanentChecked = false
                        }

                        Toggle(L("Açık uygulamaları atla", "Skip running apps"), isOn: $skipRunningApps)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .font(.system(size: 11))
                    }

                    if adminItemCount > 0 {
                        HStack(spacing: 8) {
                            Image(systemName: "key.fill")
                                .foregroundStyle(ArinTheme.gold)
                            Text(L(
                                "Sepette yönetici izni gerektiren \(adminItemCount) öğe var. Başlatınca macOS Touch ID / yönetici şifresi penceresi tek seferlik açılır (sistem öğeleri resmi Apple aracıyla veya doğrudan temizlenir).",
                                "Basket contains \(adminItemCount) item(s) requiring admin privileges. macOS Touch ID / password prompt will appear once (system items clean directly via official Apple tools)."
                            ))
                            .font(.system(size: 10.5))
                            .foregroundStyle(ArinTheme.gold)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(ArinTheme.gold.opacity(0.11)))
                    }

                    if deletionMode == .permanentDelete {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Toggle(L("Kalıcı silmenin geri alınamayacağını onaylıyorum (Çöp Kutusu kullanılmaz).", "I confirm permanent deletion cannot be undone (bypasses Trash)."), isOn: $confirmPermanentChecked)
                                .toggleStyle(.checkbox)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(.red.opacity(0.95))
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.12)))
                    } else if hasNonCacheItems {
                        Text(L("Not: Sepette saf cache dışında öğeler (artık/veri) var. Çöp Kutusuna Taşı seçili olduğu için gerekirse geri yükleyebilirsiniz.", "Note: Basket includes non-cache items (orphans/data). Move to Trash is active so you can restore if needed."))
                            .font(.system(size: 10.5))
                            .foregroundStyle(ArinTheme.gold)
                    }

                    HStack {
                        Button(L("Vazgeç", "Cancel")) {
                            dismiss()
                        }
                        .buttonStyle(.bordered)

                        Spacer()

                        let canRun = (deletionMode == .moveToTrash) || confirmPermanentChecked
                        Button {
                            Task {
                                await coordinator.executeBasket(mode: deletionMode, skipRunningApps: skipRunningApps)
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: adminItemCount > 0 ? "key.fill" : (deletionMode == .moveToTrash ? "trash.fill" : "flame.fill"))
                                Text(actionButtonTitle)
                                    .font(.system(size: 12.5, weight: .bold))
                            }
                            .foregroundStyle(deletionMode == .moveToTrash ? .black : .white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(deletionMode == .moveToTrash ? ArinTheme.emerald : Color.red))
                        }
                        .buttonStyle(.plain)
                        .disabled(!canRun)
                        .opacity(canRun ? 1 : 0.45)
                    }
                }
            }
            .padding(16)
            .background(Color.black.opacity(0.24))
        }
        .background(ArinTheme.canvas)
    }
}
