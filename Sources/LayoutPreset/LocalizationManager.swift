import Foundation

enum AppLanguage: String, CaseIterable {
  case en
  case ko

  var label: String {
    switch self {
    case .en:
      return "English"
    case .ko:
      return "한국어"
    }
  }
}

final class LocalizationManager: ObservableObject {
  private static let storageKey = "AppLanguage"

  @Published var currentLanguage: AppLanguage {
    didSet {
      UserDefaults.standard.set(currentLanguage.rawValue, forKey: Self.storageKey)
    }
  }

  private var localizedBundle: Bundle {
    let moduleBundle = Bundle.module
    if let path = moduleBundle.path(forResource: currentLanguage.rawValue, ofType: "lproj"),
       let bundle = Bundle(path: path) {
      return bundle
    }
    return moduleBundle
  }

  var locale: Locale {
    Locale(identifier: currentLanguage.rawValue)
  }

  init() {
    if let saved = UserDefaults.standard.string(forKey: Self.storageKey),
       let language = AppLanguage(rawValue: saved) {
      currentLanguage = language
      return
    }

    let preferred = Locale.preferredLanguages.first ?? "en"
    if preferred.hasPrefix("ko") {
      currentLanguage = .ko
    } else {
      currentLanguage = .en
    }
  }

  func localized(_ key: String, arguments: [CVarArg] = []) -> String {
    let value = localizedBundle.localizedString(forKey: key, value: key, table: "Localizable")
    guard !arguments.isEmpty else {
      return value
    }
    return String(format: value, locale: locale, arguments: arguments)
  }

  func localized(_ key: String, _ arguments: CVarArg...) -> String {
    localized(key, arguments: arguments)
  }

  func toggleLanguage() {
    currentLanguage = (currentLanguage == .en) ? .ko : .en
  }
}
