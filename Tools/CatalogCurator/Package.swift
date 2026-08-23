// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "CatalogCurator",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(path: "../../../SwiftChessTools"),
    ],
    targets: [
        .executableTarget(
            name: "CatalogCurator",
            dependencies: [
                .product(name: "ChessCore", package: "SwiftChessTools"),
            ]
        ),
        .testTarget(
            name: "CatalogCuratorTests",
            dependencies: ["CatalogCurator"]
        ),
    ]
)
