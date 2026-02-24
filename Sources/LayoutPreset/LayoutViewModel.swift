import Combine
import Foundation

@MainActor
final class LayoutViewModel: ObservableObject {
  private enum Action {
    case none
    case saving
    case restoring
  }

  private let localization: LocalizationManager
  @Published var layouts: [SavedLayout] = []
  @Published var layoutName: String = ""
  @Published private(set) var statusMessage: String = ""
  private var statusMessageKey: String = "status_initializing_complete"
  private var statusMessageArguments: [CVarArg] = []
  private var statusMessageSuffixKey: String?
  @Published private(set) var currentAction: String = ""
  @Published private(set) var restoringLayoutId: UUID?

  private let store = LayoutStore()
  private let manager = AccessibilityWindowManager()
  private var cancellables = Set<AnyCancellable>()
  private var action: Action = .none

  init(localization: LocalizationManager) {
    self.localization = localization
    layouts = store.loadLayouts()
    setStatus("status_initializing_complete")

    localization.$currentLanguage
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in
        self?.refreshLocalizedStatus()
      }
      .store(in: &cancellables)
  }

  func refresh() {
    layouts = store.loadLayouts()
    if layouts.isEmpty {
      setStatus("status_no_layouts")
    }
  }

  func saveCurrentLayout() {
    guard !isBusy else {
      return
    }

    Task { @MainActor in
      self.setAction(.saving)
      defer { self.setAction(.none) }
      await Task.yield()

      guard self.manager.ensureAccessibilityPermission() else {
        self.setStatus("permission_required")
        return
      }

      let rawName = self.layoutName.trimmingCharacters(in: .whitespacesAndNewlines)
      let fallbackName = self.localization.localized("layout_name_default")
      let baseName = rawName.isEmpty ? fallbackName : rawName
      let name = self.uniqueLayoutName(for: baseName)

      guard let layout = self.manager.captureCurrentLayout(name: name) else {
        self.setStatus("status_no_window_info")
        return
      }

      self.layouts.insert(layout, at: 0)
      self.layouts.sort { $0.createdAt > $1.createdAt }
      self.store.saveLayouts(self.layouts)
      self.setStatus("status_layout_saved", layout.name)
    }
  }

  private func uniqueLayoutName(for baseName: String) -> String {
    let existingNames = Set(layouts.map { $0.name })
    if !existingNames.contains(baseName) {
      return baseName
    }

    var suffix = 1
    while existingNames.contains("\(baseName)_\(suffix)") {
      suffix += 1
    }
    return "\(baseName)_\(suffix)"
  }

  func deleteLayout(_ layout: SavedLayout) {
    guard !isBusy else {
      return
    }

    layouts.removeAll { $0.id == layout.id }
    store.saveLayouts(layouts)
    if layouts.isEmpty {
      setStatus("status_layout_deleted", layout.name, suffixKey: "status_last_layout")
    } else {
      setStatus("status_layout_deleted", layout.name)
    }
  }

  func applyLayout(_ layout: SavedLayout) {
    guard !isBusy else {
      return
    }

    Task { @MainActor in
      self.setAction(.restoring)
      self.restoringLayoutId = layout.id
      defer {
        self.restoringLayoutId = nil
        self.setAction(.none)
      }
      await Task.yield()

      guard self.manager.ensureAccessibilityPermission() else {
        self.setStatus("permission_required")
        return
      }

      self.manager.apply(layout: layout)
      self.setStatus("status_layout_restoring", layout.name)
    }
  }

  private func setStatus(_ key: String, _ args: CVarArg..., suffixKey: String? = nil) {
    statusMessageKey = key
    statusMessageArguments = args
    statusMessageSuffixKey = suffixKey
    refreshLocalizedStatus()
  }

  private func refreshLocalizedStatus() {
    statusMessage = localization.localized(statusMessageKey, statusMessageArguments)
    if let suffixKey = statusMessageSuffixKey {
      statusMessage += localization.localized(suffixKey)
    }
  }

  private func setAction(_ newAction: Action) {
    action = newAction
    switch newAction {
    case .none:
      currentAction = ""
    case .saving:
      currentAction = "saving"
    case .restoring:
      currentAction = "restoring"
    }
  }

  var isBusy: Bool {
    action != .none
  }

  var isSaving: Bool {
    action == .saving
  }

  func isRestoring(layoutId: UUID) -> Bool {
    action == .restoring && restoringLayoutId == layoutId
  }
}
