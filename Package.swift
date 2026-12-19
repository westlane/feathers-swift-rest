// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "FeathersSwiftRest",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
        .watchOS(.v11),
        .visionOS(.v2),
    ],
    products: [
        .library(name: "FeathersSwiftRest", targets: ["FeathersSwiftRest"]),
    ],
    dependencies: [
        .package(url: "https://github.com/Alamofire/Alamofire", from: "5.8.0"),
        .package(url: "https://github.com/ReactiveCocoa/ReactiveSwift", from: "7.0.0"),
        .package(url: "https://github.com/westlane/feathers-swift.git", revision: "668253ea613bedb4321ad4c0d6feb714b740b19a"),
    ],
    targets: [
        .target(
            name: "FeathersSwiftRest",
            dependencies: [
                .product(name: "Alamofire", package: "Alamofire"),
                .product(name: "ReactiveSwift", package: "ReactiveSwift"),
                .product(name: "Feathers", package: "feathers-swift"),
            ],
            path: "FeathersSwiftRest/Core"
        ),
        .testTarget(
            name: "FeathersSwiftRestTests",
            dependencies: [
                "FeathersSwiftRest",
                .product(name: "Feathers", package: "feathers-swift"),
            ],
            path: "Tests"
        ),
    ]
)
