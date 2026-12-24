// swift-tools-version:6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "OpenSSL-Swift",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
        .tvOS(.v13),
        .watchOS(.v6)
    ],
    products: [
        // Products define the executables and libraries a package produces, and make them visible to other packages.
        .library(
            name: "OpenSSL",
            targets: ["OpenSSL"]
        ),
        .library(
            name: "COpenSSL",
            targets: ["COpenSSL"]
        ),
        .library(
            name: "OpenSSLSwift",
            targets: ["OpenSSLSwift"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-log.git", from: "1.18.0")
    ],
    targets: .collection([
        // Targets are the basic building blocks of a package. A target can define a module or a test suite.
        // Targets can depend on other targets in this package, and on products in packages this package depends on.
        [
            .target(
                name: "COpenSSL",
                dependencies: [
                    "OpenSSL"
                ],
                path: "Sources/COpenSSL",
            ),
            .target(
                name: "OpenSSLSwift",
                dependencies: [
                    .product(name: "Logging", package: "swift-log"),
                    "COpenSSL"
                ],
                path: "Sources/OpenSSLSwift",
                swiftSettings: [
                    .enableExperimentalFeature("AccessLevelOnImport")
                ]
            ),
            .testTarget(
                name: "OpenSSLTests",
                dependencies: [
                    "OpenSSLSwift"
                ],
            )
        ],
        .productItem(
            .binaryTarget(
                name: "OpenSSL",
                url: "https://github.com/MartinLau7/OpenSSL-SPM/releases/download/3.6.5001/OpenSSL.xcframework.zip",
                checksum: "f50188506490c643715489217d32e458d06cee5579399ff616f0ce2038169fea"
            ),
            when: [.macOS, .iOS, .tvOS, .watchOS]
        ),
        .productItem(
            .binaryTarget(
                name: "OpenSSL",
                url: "https://github.com/MartinLau7/OpenSSL-SPM/releases/download/3.6.5001/OpenSSL.artifactbundle.zip",
                checksum: "717af09bd51140981fa7a1ac1d7c5ac8425ded03dacdfa7bd8066a7492d3f3bb"
            ),
            when: [.linux, .windows]
        )
    ])
)

extension Platform {
    #if os(macOS)
        static let current: Platform = .macOS
    #elseif os(iOS)
        static let current: Platform = .iOS
    #elseif os(tvOS)
        static let current: Platform = .tvOS
    #elseif os(watchOS)
        static let current: Platform = .watchOS
    #elseif os(Android)
        static let current: Platform = .android
    #elseif os(Linux)
        static let current: Platform = .linux
    #elseif os(Windows)
        static let current: Platform = .windows
    #else
        #error("Unsupported platform.")
    #endif
}

extension Array {
    fileprivate static func collection(_ items: [[Element]]) -> [Element] {
        items.flatMap { $0 }
    }

    fileprivate static func productItems(_ items: [Element], when platforms: [Platform]? = nil) -> [Element] {
        guard let platforms = platforms else { return items }
        return platforms.contains(.current) ? items : []
    }

    fileprivate static func productItem(_ item: Element, when platforms: [Platform]? = nil) -> [Element] {
        productItems([item], when: platforms)
    }
}
