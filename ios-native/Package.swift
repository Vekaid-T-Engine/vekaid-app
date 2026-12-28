// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "VEKAIDNative",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "VEKAIDNative", targets: ["VEKAIDNative"]),
        // Owner-space data: linked by the internal app only, never by the commercial app.
        .library(name: "VEKAIDInternalResources", targets: ["VEKAIDInternalResources"])
    ],
    targets: [
        .target(name: "VEKAIDNative", resources: [.process("Assets.xcassets"), .process("AcademyResources"), .process("BriefingResources"), .process("OpticsShaders.metal")]),
        .target(name: "VEKAIDInternalResources", resources: [.process("Resources")]),
        .testTarget(name: "VEKAIDNativeTests", dependencies: ["VEKAIDNative", "VEKAIDInternalResources"])
    ]
)
