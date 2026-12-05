// swift-tools-version: 6.2
import PackageDescription

// Repository maintenance tools for GMSetzer: release checks, documentation
// builds and evidence verification. The package has no dependencies and does
// not depend on the library, so it builds quickly on macOS and Linux. Run from
// the repository root:
//
//     swift run --package-path Tools/SetzerTools setzer-tools <command>
let package = Package(
    name: "SetzerTools",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "setzer-tools", targets: ["SetzerToolsCLI"])],
    targets: [
        .target(name: "SetzerToolsCore"),
        .executableTarget(name: "SetzerToolsCLI", dependencies: ["SetzerToolsCore"]),
        .testTarget(name: "SetzerToolsTests", dependencies: ["SetzerToolsCore"]),
    ]
)
