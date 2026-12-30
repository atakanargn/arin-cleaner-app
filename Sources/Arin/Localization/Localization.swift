import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case tr = "TR"
    case en = "EN"

    var id: String { rawValue }
}

@MainActor
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()

    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: storageKey)
        }
    }

    private let storageKey = "Arin.AppLanguage"

    private init() {
        if let saved = UserDefaults.standard.string(forKey: storageKey),
           let lang = AppLanguage(rawValue: saved) {
            language = lang
        } else {
            language = .tr
        }
    }

    func toggle() {
        language = (language == .tr) ? .en : .tr
    }

    func text(_ tr: String, _ en: String) -> String {
        language == .tr ? tr : en
    }
}

@MainActor
func L(_ tr: String, _ en: String) -> String {
    LanguageManager.shared.text(tr, en)
}
