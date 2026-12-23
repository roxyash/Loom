// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SceneExporter",
    dependencies: [.package(name: "Loom", path: "../../..")],
    targets: [
        .executableTarget(
            name: "SceneExporter",
            dependencies: [.product(name: "LoomBenchScenes", package: "Loom"), .product(name: "LoomCore", package: "Loom")]
        ),
    ]
)
