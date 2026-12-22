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
        .executable(name: "clerk", targets: ["clerk"]),
    ],
    targets: [
        .target(name: "ClerkModel"),
        .testTarget(name: "ClerkModelTests", dependencies: ["ClerkModel"]),
        .target(name: "ClerkStorage", dependencies: ["ClerkModel"]),
        .testTarget(name: "ClerkStorageTests", dependencies: ["ClerkStorage", "ClerkModel"]),
        .target(name: "ClerkText", dependencies: ["ClerkModel"]),
        .testTarget(name: "ClerkTextTests", dependencies: ["ClerkText"]),
        .target(name: "ClerkEngine", dependencies: ["ClerkModel", "ClerkStorage", "ClerkText"]),
        .testTarget(name: "ClerkEngineTests", dependencies: ["ClerkEngine", "ClerkModel"]),
        .executableTarget(name: "clerk", dependencies: ["ClerkModel"]),
        .testTarget(name: "clerkTests", dependencies: ["clerk"]),
    ]
)
