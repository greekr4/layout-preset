import Foundation
import CoreGraphics
import ApplicationServices

struct NormalizedFrame: Codable {
  var x: Double
  var y: Double
  var width: Double
  var height: Double
}

struct SavedWindowState: Codable, Identifiable {
  var id: String
  var appBundleIdentifier: String
  var appName: String
  var windowTitleContains: String
  var normalizedFrame: NormalizedFrame
  var screenIndex: Int?
  var screenDisplayID: UInt32?
  var screenName: String?
}

struct SavedLayout: Codable, Identifiable {
  let id: UUID
  var name: String
  var createdAt: Date
  var windows: [SavedWindowState]
  var monitorCount: Int?
  var monitorIndex: Int?
  var monitorDisplayID: UInt32?
  var monitorName: String?
}

struct LiveWindowDescriptor: Identifiable {
  let id: String
  let appBundleIdentifier: String
  let appName: String
  let title: String
  let pid: pid_t
  let indexInApp: Int
  let frame: CGRect
  let axElement: AXUIElement
}
