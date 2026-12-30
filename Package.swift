// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TwentyTwentyTwenty",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "20-20-20", targets: ["TwentyTwentyTwentyApp"]),
    ],
    targets: [
        .target(
            name: "TimerCore",
            path: "Sources/TimerCore"
        ),
        .executableTarget(
            name: "TwentyTwentyTwentyApp",
            dependencies: ["TimerCore"],
            path: "Sources/App"
        ),
        .testTarget(
            name: "TimerCoreTests",
            dependencies: ["TimerCore"],
            path: "Tests/TimerCoreTests"
        ),
    ]
)
