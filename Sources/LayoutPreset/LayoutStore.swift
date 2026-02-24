import Foundation

final class LayoutStore {
  private let fileURL: URL

  init(fileURL: URL? = nil) {
    if let fileURL {
      self.fileURL = fileURL
      return
    }

    let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
      .map { $0.appendingPathComponent("LayoutPreset") }
    if let directory {
      try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }
    self.fileURL = (directory ?? FileManager.default.temporaryDirectory).appendingPathComponent("layouts.json")
  }

  func loadLayouts() -> [SavedLayout] {
    guard let data = try? Data(contentsOf: fileURL) else {
      return []
    }
    guard let decoded = try? JSONDecoder().decode([SavedLayout].self, from: data) else {
      return []
    }
    return decoded
  }

  func saveLayouts(_ layouts: [SavedLayout]) {
    do {
      let data = try JSONEncoder().encode(layouts)
      try data.write(to: fileURL, options: .atomic)
    } catch {
      NSLog("Layout save failed: \(error.localizedDescription)")
    }
  }
}
