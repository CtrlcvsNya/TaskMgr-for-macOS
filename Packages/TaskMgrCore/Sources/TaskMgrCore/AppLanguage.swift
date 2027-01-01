import Foundation

/// Persist stable identifiers, never the translated names of the choices.
public enum AppLanguage: String, CaseIterable, Sendable {
    case system
    case english = "en"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"

    /// An explicit script takes precedence over the region (for example zh-Hans-HK).
    public func resolved(preferredLanguages: [String] = Locale.preferredLanguages) -> AppLanguage {
        guard self == .system else { return self }
        guard let first = preferredLanguages.first else { return .english }
        let language = Locale.Language(identifier: first)
        guard language.languageCode?.identifier == "zh" else { return .english }
        return language.script?.identifier == "Hant" ? .traditionalChinese : .simplifiedChinese
    }
}
