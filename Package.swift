// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "kernel",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "UUIDs", targets: ["UUIDs"]),
        .library(name: "Loader", targets: ["Loader"]),
        .library(name: "Loader Test Support", targets: ["Loader Test Support"]),

        .library(
            name: "Kernel Core",
            targets: ["Kernel Core"]
        ),

        .library(
            name: "Kernel System",
            targets: ["Kernel System"]
        ),
        .library(
            name: "Kernel Thread",
            targets: ["Kernel Thread"]
        ),
        .library(
            name: "Kernel File",
            targets: ["Kernel File"]
        ),
        .library(
            name: "Kernel Event",
            targets: ["Kernel Event"]
        ),
        .library(
            name: "Kernel Completion",
            targets: ["Kernel Completion"]
        ),
        .library(
            name: "Kernel Clock",
            targets: ["Kernel Clock"]
        ),
        .library(
            name: "Kernel Terminal",
            targets: ["Kernel Terminal"]
        ),

        .library(
            name: "Kernel",
            targets: ["Kernel"]
        ),

        .library(
            name: "Kernel Test Support",
            targets: ["Kernel Test Support"]
        ),
    ],
    traits: [
        .trait(name: "KernelTerminal", description: "Kernel Terminal and the dependencies only it needs"),
        .trait(name: "RFC9562", description: "UUIDs: version 4 and version 7 UUIDs filled from the system's random source"),
        .trait(name: "Loader", description: "Loader: dynamic libraries, symbols and metadata sections on Darwin and Linux"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc-4122", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9562", branch: "main"),
        .package(url: "https://github.com/rule-codes/loader-vocabulary", branch: "main"),
        .package(url: "https://github.com/rule-codes/serializer", branch: "main", traits: ["Either", "Map", "Pair", "Repetition", "Always", "Byte"]),
        .package(url: "https://github.com/rule-codes/parser", branch: "main", traits: ["Map", "IteratorLeaves", "Product", "Skip", "Append", "Either", "Iterator"]),
        .package(
            url: "https://github.com/rule-codes/clock",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/binary",
            branch: "main",
            traits: ["Serializer"]
        ),
        .package(
            url: "https://github.com/rule-codes/cardinal",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/tagged",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/time",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ascii",
            branch: "main",
            traits: ["Coder", "Parser", "Serializer"]
        ),
        .package(
            url: "https://github.com/rule-codes/space",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/queue",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/reference",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ownership",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/error",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/random",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/path",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/string",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/memory",
            branch: "main",
            traits: ["Lock", "Map", "Shared", "Cursor"]
        ),
        .package(
            url: "https://github.com/rule-codes/dictionary",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/hash-table",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/buffer",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/buffer-linear",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/storage",
            branch: "main",
            traits: ["Generational", "Memory"]
        ),
        .package(
            url: "https://github.com/rule-codes/memory-allocation",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/terminal",
            branch: "main",
            traits: [
                .trait(name: "Error", condition: .when(traits: ["KernelTerminal"])),
                .trait(name: "Input", condition: .when(traits: ["KernelTerminal"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/cpu", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/posix", branch: "main", traits: [.trait(name: "Loader", condition: .when(traits: ["Loader"]))]),
        .package(url: "https://github.com/rule-codes/darwin", branch: "main", traits: [.trait(name: "Loader", condition: .when(traits: ["Loader"]))]),
        .package(url: "https://github.com/rule-codes/linux", branch: "main", traits: [.trait(name: "Loader", condition: .when(traits: ["Loader"]))]),
        .package(url: "https://github.com/rule-codes/windows", branch: "main"),
        .package(url: "https://github.com/rule-codes/microsoft-windows-32", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9899", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [

        .target(
            name: "Kernel Core",
            dependencies: [
                .product(name: "Binary", package: "binary"),
                .product(name: "CPU", package: "cpu"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Time", package: "time"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Clock", package: "clock"),
                .product(name: "Error", package: "error"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Random", package: "random"),
                .product(name: "Path", package: "path"),
                .product(name: "Reference", package: "reference"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Space", package: "space"),
                .product(name: "Queue", package: "queue"),
                .product(
                    name: "POSIX Kernel",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Darwin Kernel",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Darwin System",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Linux Kernel",
                    package: "linux",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Linux System",
                    package: "linux",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows Kernel",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Clock",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Process",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Lock",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel System",
            dependencies: [
                .target(name: "Kernel Core"),
                .product(
                    name: "POSIX Kernel System",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Windows 32 Kernel System",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel Thread",
            dependencies: [
                .target(name: "Kernel Core"),
                .target(name: "Kernel System"),
                .product(name: "Error", package: "error"),
                .product(
                    name: "Linux Kernel System",
                    package: "linux",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows Kernel Thread",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows 32 Kernel System",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows 32 Kernel Thread",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(name: "Cardinal", package: "cardinal"),
            ]
        ),

        .target(
            name: "Kernel File",
            dependencies: [
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions"),
                .target(name: "Kernel Core"),
                .product(name: "Either", package: "either"),
                .product(name: "String", package: "string"),
                .product(name: "Error", package: "error"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Path", package: "path"),
                .product(
                    name: "Darwin Kernel",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Linux Kernel File",
                    package: "linux",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows Kernel File",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel Event",
            dependencies: [
                .target(name: "Kernel Core"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(name: "Hash Indexed Primitive", package: "hash-table"),
                .product(name: "Buffer", package: "buffer"),
                .product(
                    name: "Buffer Linear Primitive",
                    package: "buffer-linear"
                ),
                .product(
                    name: "Buffer Linear",
                    package: "buffer-linear"
                ),
                .product(name: "Storage", package: "storage"),
                .product(name: "Memory", package: "memory"),
                .product(
                    name: "Memory Allocator",
                    package: "memory-allocation"
                ),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Darwin Kernel",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Linux Kernel Event",
                    package: "linux",
                    condition: .when(platforms: [.linux])
                ),
            ]
        ),

        .target(
            name: "Kernel Completion",
            dependencies: [
                .target(name: "Kernel Core"),

                .target(name: "Kernel Event"),
                .product(name: "Error", package: "error"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Tagged", package: "tagged"),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "POSIX Kernel File",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Linux Kernel IO Uring",
                    package: "linux",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows Kernel File",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel Clock",
            dependencies: [
                .product(name: "Clock", package: "clock"),
                .product(
                    name: "POSIX Kernel Clock",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Windows Kernel Clock",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel Terminal",
            dependencies: [
                .target(name: "Kernel Core"),
                .product(name: "Error", package: "error"),
                .product(name: "Terminal", package: "terminal"),
                .product(
                    name: "POSIX Kernel Terminal",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
            ]
        ),

        .target(
            name: "Kernel",
            dependencies: [
                .target(name: "Kernel Core"),
                .target(name: "Kernel System"),
                .target(name: "Kernel Thread"),
                .target(name: "Kernel File"),
                .target(name: "Kernel Event"),
                .target(name: "Kernel Completion"),
                .target(name: "Kernel Clock"),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "POSIX Kernel Directory",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "POSIX Kernel Socket",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "POSIX Kernel Socket Address",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "POSIX Kernel Lock",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Windows Kernel Descriptor",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Lock",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Socket",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel Test Support",
            dependencies: [
                .target(name: "Kernel"),
                .product(name: "ISO 9899 String", package: "iso-9899"),
                .product(name: "Binary", package: "binary"),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
            ],
            path: "Tests/Support",
            exclude: ["_Lock Test Process"]
        ),

        .executableTarget(
            name: "_Lock Test Process",
            dependencies: [
                .target(name: "Kernel"),
                .product(name: "Binary", package: "binary"),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
            ],
            path: "Tests/Support/_Lock Test Process"
        ),
        .testTarget(
            name: "Kernel Tests",
            dependencies: [
                .target(name: "Kernel"),
                .target(name: "Kernel Core"),
                .target(name: "Kernel Thread"),
                .target(name: "Kernel File"),
                .target(name: "Kernel Event"),
                .target(name: "Kernel Completion"),
                .target(name: "Kernel Test Support"),
                .product(
                    name: "Tagged",
                    package: "tagged"
                ),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
                .product(name: "Error", package: "error"),
                .product(name: "Path", package: "path"),
                .product(
                    name: "Windows Kernel File",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
            ],
            path: "Tests/Kernel Tests"
        ),
        .target(name: "Type Metadata Shims"),
        .target(
            name: "Loader",
            dependencies: [
                .target(name: "Type Metadata Shims"),
                .product(name: "Loader Vocabulary", package: "loader-vocabulary", condition: .when(traits: ["Loader"])),
                .product(
                    name: "POSIX Loader",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Loader"])
                ),
                .product(
                    name: "Darwin Loader",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS], traits: ["Loader"])
                ),
                .product(name: "Linux Loader", package: "linux", condition: .when(platforms: [.linux], traits: ["Loader"])),
            ]
        ),
        .target(
            name: "Loader Test Support",
            dependencies: [
                .target(name: "Loader")
            ],
            path: "Tests/Loader Support"
        ),
        .testTarget(
            name: "Loader Tests",
            dependencies: [
                .target(name: "Loader"),
                .target(name: "Loader Test Support"),
            ]
        ),
        .target(
            name: "UUIDs",
            dependencies: [
                .target(name: "Kernel Core"),
                .product(name: "Random", package: "random"),
                .product(name: "RFC 4122", package: "ietf-rfc-4122", condition: .when(traits: ["RFC9562"])),
                .product(name: "RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["RFC9562"])),
            ]
        ),
        .testTarget(
            name: "UUIDs Tests",
            dependencies: [
                .target(name: "UUIDs")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    let ecosystem: [SwiftSetting] = [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableExperimentalFeature("Lifetimes"),
        .enableUpcomingFeature("InferIsolatedConformances"),
    ]

    let package: [SwiftSetting] = []

    target.swiftSettings = (target.swiftSettings ?? []) + ecosystem + package
}
