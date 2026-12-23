// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ClerkKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ClerkModel", targets: ["ClerkModel"]),
        .library(name: "ClerkStorage", targets: ["ClerkStorage"]),
        .library(name: "ClerkText", targets: ["ClerkText"]),
        .library(name: "ClerkIndex", targets: ["ClerkIndex"]),
        .library(name: "ClerkEngine", targets: ["ClerkEngine"]),
        .library(name: "ClerkClassify", targets: ["ClerkClassify"]),
        .library(name: "ClerkApp", targets: ["ClerkApp"]),
        .executable(name: "clerk", targets: ["clerk"]),
    ],
    targets: [
        .target(name: "ClerkModel"),
        .testTarget(name: "ClerkModelTests", dependencies: ["ClerkModel"]),
        .target(name: "ClerkStorage", dependencies: ["ClerkModel"]),
        .testTarget(name: "ClerkStorageTests", dependencies: ["ClerkStorage", "ClerkModel"]),
        .target(name: "ClerkText", dependencies: ["ClerkModel"]),
        .testTarget(name: "ClerkTextTests", dependencies: ["ClerkText"]),
        .target(name: "ClerkClassify", dependencies: ["ClerkModel"]),
        .testTarget(name: "ClerkClassifyTests", dependencies: ["ClerkClassify", "ClerkModel"]),
        .target(name: "ClerkIndex", dependencies: ["ClerkModel", "ClerkStorage"]),
        .testTarget(name: "ClerkIndexTests", dependencies: ["ClerkIndex", "ClerkModel"]),
        .target(name: "ClerkEngine", dependencies: ["ClerkModel", "ClerkStorage", "ClerkText", "ClerkClassify", "ClerkIndex"]),
        .testTarget(name: "ClerkEngineTests", dependencies: ["ClerkEngine", "ClerkModel", "ClerkText", "ClerkClassify", "ClerkStorage", "ClerkIndex"]),
        .target(name: "ClerkApp", dependencies: ["ClerkModel", "ClerkStorage", "ClerkEngine", "ClerkClassify", "ClerkText", "ClerkIndex"]),
        .testTarget(name: "ClerkAppTests", dependencies: ["ClerkApp", "ClerkEngine", "ClerkIndex", "ClerkModel", "ClerkStorage"]),
        .executableTarget(name: "clerk", dependencies: ["ClerkModel"]),
        .testTarget(name: "clerkTests", dependencies: ["clerk"]),
    ]
)
