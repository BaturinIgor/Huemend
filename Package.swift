// swift-tools-version:5.9
import PackageDescription

// Ядро Huemend без UIKit: правила поля, генераторы, заказы, сюрпризы, локации.
// Собирается и тестируется на Linux (CI), к приложению подключается как локальный пакет.
let package = Package(
    name: "HueCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "HueCore", targets: ["HueCore"])
    ],
    targets: [
        .target(name: "HueCore", path: "Sources/HueCore"),
        .testTarget(name: "HueCoreTests", dependencies: ["HueCore"], path: "Tests/HueCoreTests")
    ]
)
