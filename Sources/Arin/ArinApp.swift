import SwiftUI
import AppKit

@main
struct ArinApp: App {
    @StateObject private var coordinator = AppCoordinator()
    @StateObject private var lang = LanguageManager.shared
    @State private var didBootstrap = false

    init() {
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--export-screenshots"), idx + 1 < args.count {
            let outDir = args[idx + 1]
            NSApplication.shared.setActivationPolicy(.accessory)
            Task { @MainActor in
                DemoSnapshotExporter.exportAll(to: outDir)
                NSApp.terminate(nil)
            }
        } else {
            NSApplication.shared.setActivationPolicy(.regular)
        }
    }

    var body: some Scene {
        WindowGroup("Arın", id: "main") {
            MainView()
                .environmentObject(coordinator)
                .environmentObject(lang)
                .preferredColorScheme(.dark)
                .frame(minWidth: 960, idealWidth: 1100, minHeight: 660, idealHeight: 740)
                .onAppear {
                    if !didBootstrap {
                        didBootstrap = true
                        coordinator.startFullScan()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .commands {
            CommandMenu("Arın") {
                Button(lang.text("Sistemi Yeniden Tara", "Rescan System")) {
                    coordinator.startFullScan()
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button(lang.text("Tüm Saf Cache'leri Sepete Ekle", "Stage All Safe Caches")) {
                    coordinator.stageAllPureSafeCaches(skipRunning: true)
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])

                Divider()

                Button(lang.text("Dil Değiştir (TR / EN)", "Switch Language (TR / EN)")) {
                    lang.toggle()
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            }
        }

        MenuBarExtra {
            MenuBarView()
                .environmentObject(coordinator)
                .environmentObject(lang)
                .preferredColorScheme(.dark)
                .onAppear {
                    if !didBootstrap {
                        didBootstrap = true
                        coordinator.startFullScan()
                    } else {
                        coordinator.refreshVolumeAndPermissions()
                    }
                }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: coordinator.isScanning ? "sparkles" : "internaldrive.fill")
                if coordinator.volumeStats.rawAvailableBytes > 0 {
                    Text(ByteFormat.compact(coordinator.volumeStats.rawAvailableBytes))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
