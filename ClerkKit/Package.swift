// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ClerkKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "ClerkModel", targets: ["ClerkModel"]),
        .library(name: "ClerkStorage", targets: ["ClerkStorage"]),
        .library(name: "ClerkText", targets: ["ClerkText"]),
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
        .target(name: "ClerkEngine", dependencies: ["ClerkModel", "ClerkStorage", "ClerkText", "ClerkClassify"]),
        .testTarget(name: "ClerkEngineTests", dependencies: ["ClerkEngine", "ClerkModel", "ClerkText", "ClerkClassify", "ClerkStorage"]),
        .target(name: "ClerkApp", dependencies: ["ClerkModel", "ClerkStorage", "ClerkEngine", "ClerkClassify", "ClerkText"]),
        .testTarget(name: "ClerkAppTests", dependencies: ["ClerkApp", "ClerkEngine", "ClerkModel", "ClerkStorage"]),
        .executableTarget(name: "clerk", dependencies: ["ClerkModel"]),
        .testTarget(name: "clerkTests", dependencies: ["clerk"]),
    ]
)
