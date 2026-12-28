// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "RiceMathCombinatorics",
    products: [
        .library(name: "RiceMathCombinatorics", targets: ["RiceMathCombinatorics"]),
        .executable(name: "RiceMathCombinatoricsExample", targets: ["RiceMathCombinatoricsExample"]),
    ],
    targets: [
        .systemLibrary(name: "CRiceMathCombinatorics", path: "Sources/CRiceMathCombinatorics"),
        .target(name: "RiceMathCombinatorics", dependencies: ["CRiceMathCombinatorics"]),
        .executableTarget(name: "RiceMathCombinatoricsExample", dependencies: ["RiceMathCombinatorics"]),
        .testTarget(
            name: "RiceMathCombinatoricsTests",
            dependencies: ["RiceMathCombinatorics"],
            path: "tests/RiceMathCombinatoricsTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
