// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "iso-14496-22",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "ISO 14496-22", targets: ["ISO 14496-22"]),
        .library(name: "ISO 14496-22 Test Support", targets: ["ISO 14496-22 Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/iso-14496", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/binary",
            branch: "main",
            traits: ["Cursor"]
        ),
        .package(
            url: "https://github.com/rule-codes/byte",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/span", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/geometry",
            branch: "main",
            traits: ["Affine"]
        ),
    ],
    targets: [
        .target(
            name: "ISO 14496-22",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .product(name: "ISO 14496", package: "iso-14496"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Span", package: "span"),
                .product(name: "Geometry", package: "geometry"),
                .product(name: "Numeric", package: "numeric"),
            ]
        ),
        .target(
            name: "ISO 14496-22 Test Support",
            dependencies: [
                .target(name: "ISO 14496-22"),
                .product(name: "Byte Test Support", package: "byte"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "ISO 14496-22 Tests",
            dependencies: [
                .target(name: "ISO 14496-22"),
                .target(name: "ISO 14496-22 Test Support"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Geometry", package: "geometry"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Process", package: "process"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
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
