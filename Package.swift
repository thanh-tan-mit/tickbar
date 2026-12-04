// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Tickbar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "Tickbar", path: "Sources/Tickbar")
    ]
)
