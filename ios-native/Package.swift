// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "VEKAIDNative",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "VEKAIDNative", targets: ["VEKAIDNative"]),
        // Owner-space data: linked by the internal app only, never by the commercial app.
        .library(name: "VEKAIDInternalResources", targets: ["VEKAIDInternalResources"])
    ],
    dependencies: [.package(url: "https://github.com/FluidInference/FluidAudio.git", exact: "0.17.7")],
    targets: [
        .target(name: "VEKAIDNative", dependencies: [.product(name: "FluidAudio", package: "FluidAudio")], resources: [.process("Assets.xcassets"), .process("AcademyResources"), .process("BriefingResources"), .process("OpticsShaders.metal")]),
        .target(name: "VEKAIDInternalResources", resources: [.process("Resources")]),
        .testTarget(name: "VEKAIDNativeTests", dependencies: ["VEKAIDNative", "VEKAIDInternalResources"])
    ]
)
