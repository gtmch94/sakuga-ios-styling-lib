// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SakugaSwift",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "SakugaSwift", targets: ["SakugaSwift"]),
        .library(name: "SakugaNative", targets: ["SakugaNative"]),
        .library(name: "SakugaInk", targets: ["SakugaInk"])
    ],
    targets: [
        .target(name: "SakugaInk"),
        .target(name: "SakugaNative", dependencies: ["SakugaInk"], path: "Sources/SakugaSwift",
                resources: [.process("Resources")]),
        .target(name: "SakugaSwift", dependencies: ["SakugaNative"], path: "Sources/SakugaReference",
                resources: [.copy("Original")]),
        .testTarget(name: "SakugaNativeTests", dependencies: ["SakugaNative", "SakugaInk"])
    ]
)
