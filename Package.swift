// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "WeChatTweakNext",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(
            name: "wechattweak",
            targets: ["WeChatTweakCLI"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.6.0")
    ],
    targets: [
        .target(
            name: "WeChatTweakCore",
            resources: [
                .copy("config.json")
            ]
        ),
        .executableTarget(
            name: "WeChatTweakCLI",
            dependencies: [
                "WeChatTweakCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        ),
        .testTarget(
            name: "WeChatTweakNextTests",
            dependencies: [
                "WeChatTweakCore"
            ]
        )
    ]
)
