// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ietf-rfc-7541",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "IETF RFC 7541", targets: ["IETF RFC 7541"]),
        .library(name: "IETF RFC 7541 Test Support", targets: ["IETF RFC 7541 Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/bit", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/huffman", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 7541",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Bit Pattern", package: "bit"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Huffman", package: "huffman"),
                .product(name: "Index", package: "index"),
            ]
        ),
        .target(
            name: "IETF RFC 7541 Test Support",
            dependencies: [
                .target(name: "IETF RFC 7541")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "IETF RFC 7541 Tests",
            dependencies: [
                .target(name: "IETF RFC 7541"),
                .target(name: "IETF RFC 7541 Test Support"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "File System", package: "file-system"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Index", package: "index"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            exclude: ["Fixtures"]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
