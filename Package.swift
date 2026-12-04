// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MacAppLock",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "MacAppLock", targets: ["MacAppLock"])
    ],
    targets: [
        .executableTarget(
            name: "MacAppLock",
            path: "Sources/MacAppLock"
        ),
        .testTarget(
            name: "MacAppLockTests",
            dependencies: ["MacAppLock"],
            path: "Tests/MacAppLockTests"
        )
    ]
)
