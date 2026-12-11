// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "IndependentLintConsumer",
    platforms: [.macOS(.v15)],
    dependencies: [.package(url: "https://github.com/kerker00/GMSetzer.git",
        revision: "5d142ff225e7461a2dba0d69657bdbb12571388e")],
    targets: [.executableTarget(name: "Consumer", dependencies: [
        .product(name: "GMSetzer", package: "GMSetzer"),
        .product(name: "SetzerSyntax", package: "GMSetzer"),
        .product(name: "SetzerParser", package: "GMSetzer"),
        .product(name: "SetzerExtensions", package: "GMSetzer"),
        .product(name: "SetzerHTML", package: "GMSetzer"),
        .product(name: "SetzerAnalysis", package: "GMSetzer")
    ], swiftSettings: [.enableUpcomingFeature("ExistentialAny"),
                       .enableUpcomingFeature("InternalImportsByDefault")])]
)
