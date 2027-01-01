import Foundation
import TaskMgrCore

/// Select a bundle explicitly so AppKit and SwiftUI can change language without relaunching.
nonisolated struct AppStrings: Sendable {
    let locale: Locale
    private let bundle: Bundle?

    init(_ preference: AppLanguage) {
        let language = preference.resolved()
        locale = preference == .system ? .autoupdatingCurrent : Locale(identifier: language.rawValue)
        bundle = Bundle.main.url(forResource: language.rawValue, withExtension: "lproj")
            .flatMap { Bundle(url: $0) }
    }

    func text(_ key: String) -> String {
        bundle?.localizedString(forKey: key, value: key, table: nil) ?? key
    }
}

/// Only UI strings are translated. Arguments such as process names are treated as data.
func tr(_ key: String, _ arguments: String...) -> String {
    let text = AppPrefs.shared.strings.text(key)
    return arguments.isEmpty ? text : String(format: text, arguments: arguments)
}
