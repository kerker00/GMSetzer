// swift-tools-version: 6.2
import PackageDescription

// A development-only black-box adapter. No foreign dependency enters GMSetzer.
let package = Package(
    name: "LintReference",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "lint-reference", targets: ["LintReferenceCLI"])],
    dependencies: [.package(path: "../..")],
    targets: [
        .target(name: "LintReferenceCore", dependencies: [.product(name: "GMSetzer", package: "GMSetzer")]),
        .executableTarget(name: "LintReferenceCLI", dependencies: ["LintReferenceCore"]),
        .testTarget(name: "LintReferenceTests", dependencies: ["LintReferenceCore"]),
    ]
)
