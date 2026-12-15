// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "TeXTap", platforms: [.macOS(.v13)], products: [.executable(name: "TeXTap", targets: ["TeXTap"])], targets: [
    .executableTarget(name: "TeXTap", resources: [.copy("Resources")]),
    .testTarget(name: "TeXTapTests", dependencies: ["TeXTap"])
])
