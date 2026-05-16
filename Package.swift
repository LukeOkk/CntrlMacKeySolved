// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "CntrlMacKeySolved",
    platforms: [.macOS(.v11)],
    targets: [
        .executableTarget(
            name: "CntrlMacKeySolved",
            path: "Sources/CntrlMacKeySolved"
        )
    ]
)
