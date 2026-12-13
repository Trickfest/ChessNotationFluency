// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "OpeningIndex",
    platforms: [.macOS(.v26)],
    dependencies: [.package(path: "../../../SwiftChessTools")],
    targets: [
        .executableTarget(name: "OpeningIndex", dependencies: [
            .product(name: "ChessCore", package: "SwiftChessTools")
        ])
    ]
)
