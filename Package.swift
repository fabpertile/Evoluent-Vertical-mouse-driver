// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "EvoluentControl",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "EvoluentControl", targets: ["EvoluentControl"])
    ],
    targets: [
        .executableTarget(
            name: "EvoluentControl",
            path: "Sources/EvoluentControl",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("CoreGraphics")
            ]
        )
    ],
    swiftLanguageVersions: [.v5]
)
