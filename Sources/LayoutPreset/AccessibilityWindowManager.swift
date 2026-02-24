import Foundation
import AppKit
import ApplicationServices
import CoreGraphics

final class AccessibilityWindowManager {
  private struct ScreenRef {
    let index: Int
    let displayID: UInt32
    let name: String
  }

  func ensureAccessibilityPermission() -> Bool {
    let options: CFDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
    return AXIsProcessTrustedWithOptions(options)
  }

  func captureCurrentLayout(name: String) -> SavedLayout? {
    guard ensureAccessibilityPermission() else { return nil }

    let liveWindows = currentWindows()
    guard !liveWindows.isEmpty else { return nil }

    let savedWindows = liveWindows.compactMap { window -> SavedWindowState? in
      let screen = screenRef(for: window.frame)
      guard let normalized = normalizedFrame(for: window.frame) else {
        return nil
      }

      let titleKey = window.title.trimmingCharacters(in: .whitespacesAndNewlines)
      let contains = titleKey.isEmpty ? window.appName : titleKey

      return SavedWindowState(
        id: window.id,
        appBundleIdentifier: window.appBundleIdentifier,
        appName: window.appName,
        windowTitleContains: contains,
        normalizedFrame: normalized,
        screenIndex: screen.index,
        screenDisplayID: screen.displayID,
        screenName: screen.name
      )
    }

    guard !savedWindows.isEmpty else { return nil }

    return SavedLayout(
      id: UUID(),
      name: name,
      createdAt: Date(),
      windows: savedWindows,
      monitorCount: nil,
      monitorIndex: nil,
      monitorDisplayID: nil,
      monitorName: nil
    )
  }

  func apply(layout: SavedLayout) {
    guard ensureAccessibilityPermission() else { return }
    let liveWindows = currentWindows()
    var usedWindowIDs: Set<String> = []

    for saved in layout.windows {
      guard let target = matchWindow(for: saved, in: liveWindows, used: usedWindowIDs) else {
        continue
      }
      usedWindowIDs.insert(target.id)

      if let frame = absoluteFrame(
        from: saved.normalizedFrame,
        screenDisplayID: saved.screenDisplayID,
        screenIndex: saved.screenIndex
      ) {
        setFrame(target.axElement, to: frame)
      }
    }
  }

  func currentWindows() -> [LiveWindowDescriptor] {
    guard ensureAccessibilityPermission() else { return [] }

    var result: [LiveWindowDescriptor] = []
    let runningApps = NSWorkspace.shared.runningApplications

    for app in runningApps where app.activationPolicy == .regular || app.activationPolicy == .accessory {
      guard let bundleID = app.bundleIdentifier else { continue }
      let appElement = AXUIElementCreateApplication(app.processIdentifier)

      var windowsValue: CFTypeRef?
      let resultCode = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsValue)
      guard resultCode == .success, let rawWindows = windowsValue as? [AXUIElement] else {
        continue
      }

      for (index, window) in rawWindows.enumerated() {
        if isWindowMinimized(window) {
          continue
        }

        guard let frame = frame(of: window) else {
          continue
        }

        let title = windowTitle(of: window)
        let descriptor = LiveWindowDescriptor(
          id: "\(app.processIdentifier)-\(index)-\(bundleID)",
          appBundleIdentifier: bundleID,
          appName: app.localizedName ?? bundleID,
          title: title,
          pid: app.processIdentifier,
          indexInApp: index,
          frame: frame,
          axElement: window
        )

        result.append(descriptor)
      }
    }

    return result
  }

  private func matchWindow(
    for saved: SavedWindowState,
    in windows: [LiveWindowDescriptor],
    used: Set<String>
  ) -> LiveWindowDescriptor? {
    let candidates = windows.filter {
      $0.appBundleIdentifier == saved.appBundleIdentifier && !used.contains($0.id)
    }

    if let titleMatch = candidates.first(where: {
      $0.title.localizedCaseInsensitiveContains(saved.windowTitleContains)
    }) {
      return titleMatch
    }

    return candidates.first
  }

  private func isWindowMinimized(_ window: AXUIElement) -> Bool {
    var minimizedValue: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute as CFString, &minimizedValue)
    if result != .success || minimizedValue == nil {
      return false
    }

    if let number = minimizedValue as? NSNumber {
      return number.boolValue
    }

    return false
  }

  private func windowTitle(of window: AXUIElement) -> String {
    var titleValue: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleValue)
    guard result == .success, let raw = titleValue as? String else {
      return ""
    }
    return raw
  }

  private func frame(of window: AXUIElement) -> CGRect? {
    var positionValue: CFTypeRef?
    var sizeValue: CFTypeRef?

    let positionResult = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue)
    let sizeResult = AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue)
    guard positionResult == .success,
          sizeResult == .success,
          let rawPosValue = positionValue,
          let rawSizeValue = sizeValue else {
      return nil
    }

    let rawPos = rawPosValue as! AXValue
    let rawSize = rawSizeValue as! AXValue

    var position = CGPoint.zero
    var size = CGSize.zero

    guard AXValueGetType(rawPos) == .cgPoint,
          AXValueGetType(rawSize) == .cgSize else {
      return nil
    }

    AXValueGetValue(rawPos, .cgPoint, &position)
    AXValueGetValue(rawSize, .cgSize, &size)

    return CGRect(origin: position, size: size)
  }

  private func normalizedFrame(for frame: CGRect) -> NormalizedFrame? {
    let screens = NSScreen.screens
    let index = screenIndex(for: frame)
    guard let targetScreen = screens[safe: index] ?? NSScreen.main else {
      return nil
    }

    let area = targetScreen.visibleFrame
    guard area.width > 0, area.height > 0 else {
      return nil
    }

    return NormalizedFrame(
      x: Double((frame.origin.x - area.minX) / area.width),
      y: Double((frame.origin.y - area.minY) / area.height),
      width: Double(frame.width / area.width),
      height: Double(frame.height / area.height)
    )
  }

  private func absoluteFrame(
    from normalized: NormalizedFrame,
    screenDisplayID: UInt32?,
    screenIndex: Int?
  ) -> CGRect? {
    let screens = NSScreen.screens
    guard !screens.isEmpty else { return nil }

    let targetScreen = screenDisplayID.flatMap { id in
      screens.first(where: { screen in
        guard let candidateID = screenDisplayIDValue(screen) else { return false }
        return candidateID == id
      })
    }
    ?? screens[safe: screenIndex ?? 0]
    ?? screens.first

    guard let area = targetScreen?.visibleFrame, area.width > 0, area.height > 0 else {
      return nil
    }

    let x = area.minX + area.width * CGFloat(normalized.x)
    let y = area.minY + area.height * CGFloat(normalized.y)
    let width = area.width * CGFloat(normalized.width)
    let height = area.height * CGFloat(normalized.height)

    return CGRect(x: x, y: y, width: width, height: height)
  }

  private func screenRef(for frame: CGRect) -> ScreenRef {
    let screens = NSScreen.screens
    let index = screenIndex(for: frame)
    let screen = screens[safe: index] ?? NSScreen.main
    let displayID = screen.flatMap(screenDisplayIDValue) ?? 0
    let name = screen?.localizedName ?? NSLocalizedString("monitor_fallback", comment: "") + " \(index + 1)"

    return ScreenRef(index: index, displayID: displayID, name: name)
  }

  private func screenIndex(for frame: CGRect) -> Int {
    let screens = NSScreen.screens
    guard !screens.isEmpty else { return 0 }
    let center = CGPoint(x: frame.midX, y: frame.midY)

    for (index, screen) in screens.enumerated() {
      if screen.frame.contains(center) {
        return index
      }
    }

    return 0
  }

  private func screenDisplayIDValue(_ screen: NSScreen?) -> UInt32? {
    guard let screen else { return nil }
    let value = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
    guard let displayID = value as? NSNumber else { return nil }
    return displayID.uint32Value
  }

  private func setFrame(_ window: AXUIElement, to frame: CGRect) {
    var position = frame.origin
    var size = frame.size

    if let posValue = AXValueCreate(.cgPoint, &position) {
      _ = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
    }

    if let sizeValue = AXValueCreate(.cgSize, &size) {
      _ = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
    }
  }
}

private extension Array {
  subscript(safe index: Int) -> Element? {
    guard indices.contains(index) else { return nil }
    return self[index]
  }
}
