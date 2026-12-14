// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "UnscrewContent", platforms: [.iOS("18.0")],
    products: [.library(name: "UnscrewContent", targets: ["UnscrewContent"]),
               .executable(name: "UnscrewContentValidator", targets: ["UnscrewContentValidator"])],
    dependencies: [.package(path: "../../Packages/GameCore")],
    targets: [
        .target(name: "UnscrewContent", dependencies: [.product(name: "GameCore", package: "GameCore")], resources: [.copy("Resources")]),
        .executableTarget(name: "UnscrewContentValidator", dependencies: ["UnscrewContent"]),
        .testTarget(name: "UnscrewContentTests", dependencies: ["UnscrewContent"]),
    ], swiftLanguageVersions: [.v5]
)
