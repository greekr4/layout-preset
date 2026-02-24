import SwiftUI

@main
struct LayoutPresetApp: App {
  @StateObject private var localizationManager = LocalizationManager()
  @StateObject private var viewModel: LayoutViewModel
  @State private var preferredColorScheme: ColorScheme? = nil

  init() {
    let manager = LocalizationManager()
    _localizationManager = StateObject(wrappedValue: manager)
    _viewModel = StateObject(wrappedValue: LayoutViewModel(localization: manager))
  }

  var body: some Scene {
    WindowGroup(localizationManager.localized("app_title")) {
      ContentView(preferredColorScheme: $preferredColorScheme)
        .environmentObject(viewModel)
        .environmentObject(localizationManager)
        .frame(
          minWidth: 450,
          idealWidth: 450,
          maxWidth: 450,
          minHeight: 620
        )
        .preferredColorScheme(preferredColorScheme)
    }
    .windowResizability(.contentSize)
  }
}
