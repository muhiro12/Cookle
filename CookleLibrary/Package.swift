// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let kPackage = Package(
    name: "CookleLibrary",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v18),
        .watchOS(.v11)
    ],
    products: [
        .library(
            name: "CookleLibrary",
            targets: [
                "CookleLibrary"
            ]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/muhiro12/MHPlatform",
            "1.22.0"..<"2.0.0"
        )
    ],
    targets: [
        .target(
            name: "CookleLibrary",
            dependencies: [
                .product(
                    name: "MHPlatformCore",
                    package: "MHPlatform"
                )
            ],
            resources: [
                .process("SampleData/Resources")
            ]
        ),
        .testTarget(
            name: "CookleLibraryTests",
            dependencies: [
                "CookleLibrary"
            ],
            path: "Tests/Default"
        ),
        .testTarget(
            name: "CookleSchemaResearchTests",
            dependencies: [
                "CookleLibrary"
            ],
            path: "Tests/SchemaResearch"
        )
    ]
)

var package: Package {
    kPackage
}
