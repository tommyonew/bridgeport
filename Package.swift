// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "BridgeportKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "TradeFeature", targets: ["TradeFeature"]),
    ],
    targets: [
        .target(name: "BridgeContract"),
        .target(name: "BridgeHost", dependencies: ["BridgeContract"]),
        .target(name: "Markets", dependencies: ["BridgeContract"]),
        .target(name: "BridgeWeb", dependencies: ["BridgeContract", "BridgeHost"]),
        .target(name: "OrderPage", resources: [.copy("Page")]),
        .target(
            name: "TradeFeature",
            dependencies: ["BridgeContract", "BridgeHost", "BridgeWeb", "Markets", "OrderPage"]
        ),
        .testTarget(name: "BridgeContractTests", dependencies: ["BridgeContract"]),
        .testTarget(name: "BridgeHostTests", dependencies: ["BridgeContract", "BridgeHost"]),
        .testTarget(name: "MarketsTests", dependencies: ["BridgeContract", "Markets"]),
        .testTarget(name: "BridgeWebTests", dependencies: ["BridgeContract", "BridgeHost", "BridgeWeb"]),
        .testTarget(name: "OrderPageTests", dependencies: ["BridgeContract", "OrderPage"]),
        .testTarget(
            name: "TradeFeatureTests",
            dependencies: ["BridgeContract", "BridgeHost", "BridgeWeb", "Markets", "OrderPage", "TradeFeature"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
