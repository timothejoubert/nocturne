// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Nocturne",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Nocturne", path: "Sources/Nocturne")
    ]
)
