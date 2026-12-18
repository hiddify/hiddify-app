// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HiddifyMtlsSmoke",
    platforms: [.iOS(.v15)],
    products: [],
    dependencies: [
        // the core's Swift package, from `make ios-libs` or `make build-ios-libs`
        .package(path: "../../ios/Frameworks/HiddifyCore"),
    ],
    targets: [
        .testTarget(
            name: "HiddifyMtlsSmokeTests",
            dependencies: [.product(name: "HiddifyCore", package: "HiddifyCore")],
            path: "Tests/HiddifyMtlsSmokeTests",
            resources: [.copy("Fixtures")],
            linkerSettings: [
                .linkedLibrary("resolv"),
            ]
        ),
    ]
)
