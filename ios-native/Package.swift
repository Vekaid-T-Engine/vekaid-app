// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "VEKAIDNative", platforms: [.iOS(.v16)], products: [.library(name: "VEKAIDNative", targets: ["VEKAIDNative"])], targets: [.target(name: "VEKAIDNative", resources: [.process("Assets.xcassets"), .process("AcademyResources"), .process("BriefingResources"), .process("EcosystemResources")]), .testTarget(name: "VEKAIDNativeTests", dependencies: ["VEKAIDNative"])])
