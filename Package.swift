// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "LayoutPreset",
  defaultLocalization: "en",
  platforms: [
    .macOS(.v13)
  ],
  products: [
    .executable(name: "LayoutPreset", targets: ["LayoutPreset"])
  ],
  targets: [
    .executableTarget(
      name: "LayoutPreset",
      path: "Sources/LayoutPreset",
      resources: [
        .process("Resources")
      ]
    )
  ]
)
