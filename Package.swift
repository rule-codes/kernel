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
        .library(name: "Kernel UUID", targets: ["Kernel UUID"]),
        .library(name: "Kernel Loader", targets: ["Kernel Loader"]),
        .library(name: "Kernel Dependency", targets: ["Kernel Dependency"]),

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
            name: "Kernel Terminal",
            targets: ["Kernel Terminal"]
        ),
        .library(
            name: "Kernel Signal",
            targets: ["Kernel Signal"]
        ),

        .library(
            name: "Kernel",
            targets: ["Kernel"]
        ),
        .library(name: "Kernel Memory Map", targets: ["Kernel Memory Map"]),
        .library(name: "Kernel Memory Allocation", targets: ["Kernel Memory Allocation"]),
        .library(name: "Kernel Memory Allocation Collect", targets: ["Kernel Memory Allocation Collect"]),
        .library(name: "Kernel Memory Allocation Count", targets: ["Kernel Memory Allocation Count"]),
        .library(name: "Kernel Memory Allocation Benchmark", targets: ["Kernel Memory Allocation Benchmark"]),
        .library(name: "Kernel Memory Object", targets: ["Kernel Memory Object"]),
        .library(name: "Kernel Memory Object Benchmark", targets: ["Kernel Memory Object Benchmark"]),

        .library(
            name: "Kernel Test Support",
            targets: ["Kernel Test Support"]
        ),
    ],
    traits: [
        .trait(name: "Terminal", description: "Kernel Terminal and the dependencies only it needs"),
        .trait(name: "Dependency", description: "Kernel Dependency: the key `date` of the dependency values, which reads the system's clock"),
        .trait(name: "RFC9562", description: "Kernel UUID: version 4 and version 7 UUIDs filled from the system's random source"),
        .trait(name: "Loader", description: "Kernel Loader: dynamic libraries, symbols and metadata sections on Darwin and Linux, and symbols on Windows"),
        .trait(
            name: "Benchmark",
            description: "Kernel Memory Allocation Benchmark and Kernel Memory Object Benchmark: benchmark probes of allocation calls and of retains, releases and object allocations, over Benchmark"
        ),
        .trait(name: "Glob", description: "Kernel File: glob matching over the file system, which POSIX Kernel and Windows Kernel carry behind their own trait Glob"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9562", branch: "main"),
        .package(url: "https://github.com/rule-codes/loader", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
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
            url: "https://github.com/rule-codes/sendability",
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
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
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
        .package(url: "https://github.com/rule-codes/memory", branch: "main", traits: ["Lock", "Map", "Shared", "Cursor"]),
        .package(
            url: "https://github.com/rule-codes/dictionary",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/hash-table",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear"]),
        .package(
            url: "https://github.com/rule-codes/storage",
            branch: "main",
            traits: ["Generational", "Memory"]
        ),
        .package(
            url: "https://github.com/rule-codes/terminal",
            branch: "main",
            traits: [
                .trait(name: "Error", condition: .when(traits: ["Terminal"])),
                .trait(name: "Input", condition: .when(traits: ["Terminal"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/cpu", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/posix",
            branch: "main",
            traits: [
                .trait(name: "Loader", condition: .when(traits: ["Loader"])),
                .trait(name: "Glob", condition: .when(traits: ["Glob"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/iso-9945",
            branch: "main",
            traits: ["Clock", "File"]
        ),
        .package(url: "https://github.com/rule-codes/darwin", branch: "main", traits: [.trait(name: "Loader", condition: .when(traits: ["Loader"]))]),
        .package(url: "https://github.com/rule-codes/linux-kernel", branch: "main", traits: [.trait(name: "Loader", condition: .when(traits: ["Loader"]))]),
        .package(
            url: "https://github.com/rule-codes/windows",
            branch: "main",
            traits: [
                "Socket",
                .trait(name: "Glob", condition: .when(traits: ["Glob"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/microsoft-windows-32",
            branch: "main",
            traits: [
                "Kernel", "System", "Clock", "File", "IO", "MemoryMap", "StandardLibraryExtensions",
                .trait(name: "Terminal", condition: .when(traits: ["Terminal"])),
                .trait(name: "Loader", condition: .when(traits: ["Loader"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/rule-codes/apple-darwin", branch: "main", traits: [.trait(name: "Loader", condition: .when(traits: ["Loader"]))]),
        .package(url: "https://github.com/rule-codes/difference", branch: "main"),
        .package(url: "https://github.com/rule-codes/benchmark", branch: "main"),
    ],
    targets: [

        .target(
            name: "Kernel",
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
                .product(name: "Sendability", package: "sendability"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Space", package: "space"),
                .product(name: "Queue", package: "queue"),
                .product(name: "POSIX", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Directory", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Environment", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel File", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Identity", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Lock", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Memory", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Poll", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Process", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Signal", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Socket", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel System", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Terminal", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Thread", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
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
                    name: "Linux Kernel",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Descriptor",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Directory",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Environment",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel File",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Identity",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Lock",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Process",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Socket",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel System",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Thread",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "ISO 9945 Kernel Clock",
                    package: "iso-9945",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "ISO 9945 Kernel File",
                    package: "iso-9945",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "ISO 9945 Kernel Time",
                    package: "iso-9945",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Clock",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel File",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Memory Map",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Time",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(name: "String", package: "string", condition: .when(platforms: [.windows])),
            ]
        ),

        .target(
            name: "Kernel System",
            dependencies: [
                .target(name: "Kernel"),
                .product(
                    name: "POSIX Kernel System",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel System",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel Thread",
            dependencies: [
                .target(name: "Kernel"),
                .target(name: "Kernel System"),
                .product(name: "Error", package: "error"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(
                    name: "POSIX Kernel Thread",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Darwin Kernel",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Linux Kernel",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Linux Kernel Control Group",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows Kernel Thread",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel System",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Clock",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
            ]
        ),

        .target(
            name: "Kernel File",
            dependencies: [
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions"),
                .product(name: "POSIX Kernel Glob", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Glob"])),
                .product(name: "Windows Kernel Glob", package: "windows", condition: .when(platforms: [.windows], traits: ["Glob"])),
                .target(name: "Kernel"),
                .product(name: "Either", package: "either"),
                .product(name: "String", package: "string"),
                .product(name: "String Standard Library Integration", package: "string"),
                .product(name: "Error", package: "error"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Path", package: "path"),
                .product(
                    name: "Darwin Kernel",
                    package: "darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Linux Kernel",
                    package: "linux-kernel",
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
                .target(name: "Kernel"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(name: "Hash Table Indexed", package: "hash-table"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Memory", package: "memory"),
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
                    name: "Linux Kernel",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
            ]
        ),

        .target(
            name: "Kernel Completion",
            dependencies: [
                .target(name: "Kernel"),

                .target(name: "Kernel Event"),
                .product(name: "Lock", package: "lock", condition: .when(platforms: [.linux])),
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
                    name: "Linux Kernel",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Windows Kernel Completion",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(name: "Clock", package: "clock"),
            ]
        ),

        .target(
            name: "Kernel Terminal",
            dependencies: [
                .target(name: "Kernel"),
                .product(name: "Error", package: "error", condition: .when(traits: ["Terminal"])),
                .product(name: "Terminal", package: "terminal", condition: .when(traits: ["Terminal"])),
                .product(name: "Terminal Error", package: "terminal", condition: .when(traits: ["Terminal"])),
                .product(
                    name: "POSIX Kernel Terminal",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Terminal"])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Terminal",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Terminal"])
                ),
            ]
        ),

        .target(
            name: "Kernel Signal",
            dependencies: [
                .product(name: "POSIX Kernel Signal", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel File", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "POSIX Kernel Thread", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
            ]
        ),

        .executableTarget(
            name: "_Signal Test Process",
            dependencies: [
                .product(name: "ISO 9945 C Library", package: "iso-9945", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .target(name: "Kernel Signal"),
            ],
            path: "Tests/_Signal Test Process"
        ),
        .testTarget(
            name: "Kernel Terminal Tests",
            dependencies: [
                .target(name: "Kernel Terminal"),
                .product(name: "POSIX Kernel Terminal", package: "posix", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Terminal"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Terminal"])),
            ]
        ),
        .testTarget(
            name: "Kernel Signal Tests",
            dependencies: [
                .target(name: "Kernel Signal"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),

        .target(
            name: "Kernel Test Support",
            dependencies: [
                .product(name: "ISO 9945 C Library", package: "iso-9945", condition: .when(platforms: [.linux])),
                .target(name: "Kernel"),
                .target(name: "Kernel Event"),
                .target(name: "Kernel File"),
                .target(name: "Kernel Thread"),
            ],
            path: "Tests/Support"
        ),

        .executableTarget(
            name: "_Lock Test Process",
            dependencies: [
                .target(name: "Kernel"),
                .target(name: "Kernel Thread"),
                .product(name: "Binary", package: "binary"),
                .product(
                    name: "POSIX Kernel Descriptor",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
            ],
            path: "Tests/_Lock Test Process"
        ),
        .testTarget(
            name: "Kernel Tests",
            dependencies: [
                .product(name: "ISO 9945 C Library", package: "iso-9945", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .target(name: "Kernel"),
                .target(name: "Kernel Thread"),
                .target(name: "Kernel File"),
                .target(name: "Kernel Event"),
                .target(name: "Kernel Completion"),
                .target(name: "Kernel Test Support"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "CPU", package: "cpu"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocation", package: "memory"),
                .product(name: "String", package: "string"),
                .product(name: "Error", package: "error"),
                .product(name: "Path", package: "path"),
                .product(name: "String Standard Library Integration", package: "string"),
                .product(
                    name: "Windows Kernel File",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Windows Kernel Thread",
                    package: "windows",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Socket",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows])
                ),
                .product(
                    name: "Linux Kernel",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(
                    name: "Linux Kernel Control Group",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Kernel Tests"
        ),
        .target(name: "Type Metadata Shims"),
        .target(
            name: "Kernel Loader",
            dependencies: [
                .target(name: "Type Metadata Shims"),
                .product(name: "Loader", package: "loader", condition: .when(traits: ["Loader"])),
                .product(
                    name: "POSIX Loader",
                    package: "posix",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Loader"])
                ),
                .product(
                    name: "Apple Darwin Loader",
                    package: "apple-darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS], traits: ["Loader"])
                ),
                .product(name: "Linux Kernel Loader", package: "linux-kernel", condition: .when(platforms: [.linux], traits: ["Loader"])),
                .product(
                    name: "Microsoft Windows 32 Loader",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Loader"])
                ),
            ]
        ),
        .testTarget(
            name: "Kernel Loader Tests",
            dependencies: [
                .target(name: "Kernel Loader")
            ]
        ),
        .target(
            name: "Kernel Dependency",
            dependencies: [
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Dependency"])),
                .product(
                    name: "ISO 9945 Kernel Time",
                    package: "iso-9945",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Dependency"])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Time",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Dependency"])
                ),
            ]
        ),
        .testTarget(
            name: "Kernel Dependency Tests",
            dependencies: [
                .target(name: "Kernel Dependency"),
                .product(name: "Dependency Test Support", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Dependency"])),
            ]
        ),
        .target(
            name: "Kernel Memory Map",
            dependencies: [
                .target(name: "Kernel"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocation", package: "memory"),
            ]
        ),
        .testTarget(
            name: "Kernel Memory Map Tests",
            dependencies: [
                .target(name: "Kernel Memory Map"),
                .target(name: "Kernel"),
                .target(name: "Kernel Test Support"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Kernel Memory Allocation Collect",
            dependencies: [
                .product(name: "Memory Allocation", package: "memory"),
                .product(name: "Linux Kernel", package: "linux-kernel", condition: .when(platforms: [.linux])),
            ]
        ),
        .target(
            name: "Kernel Memory Allocation Count",
            dependencies: [
                .product(name: "Memory Allocation", package: "memory"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(
                    name: "Apple Darwin Memory Shims",
                    package: "apple-darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(name: "Linux Kernel Memory Shims", package: "linux-kernel", condition: .when(platforms: [.linux])),
            ]
        ),
        .target(
            name: "Kernel Memory Allocation",
            dependencies: [
                .target(name: "Kernel Memory Allocation Collect"),
                .target(name: "Kernel Memory Allocation Count"),
                .target(name: "Swift Runtime Shims", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocation", package: "memory"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Difference", package: "difference"),
                .product(
                    name: "Apple Darwin",
                    package: "apple-darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Apple Darwin Memory",
                    package: "apple-darwin",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS])
                ),
                .product(
                    name: "Linux Kernel Memory Standard",
                    package: "linux-kernel",
                    condition: .when(platforms: [.linux])
                ),
                .product(name: "Path", package: "path"),
            ]
        ),
        .testTarget(
            name: "Kernel Memory Allocation Tests",
            dependencies: [
                .target(name: "Kernel Memory Allocation"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Path", package: "path"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Kernel Memory Allocation Benchmark",
            dependencies: [
                .target(name: "Kernel Memory Allocation"),
                .product(name: "Benchmark", package: "benchmark", condition: .when(traits: ["Benchmark"])),
            ]
        ),
        .testTarget(
            name: "Kernel Memory Allocation Benchmark Tests",
            dependencies: [
                .product(name: "ISO 9945 C Library", package: "iso-9945", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .target(name: "Kernel Memory Allocation Benchmark"),
                .target(name: "Kernel Memory Allocation"),
                .product(name: "Benchmark", package: "benchmark", condition: .when(traits: ["Benchmark"])),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(name: "Swift Runtime Shims"),
        .target(
            name: "Kernel Memory Object",
            dependencies: [
                .target(name: "Swift Runtime Shims"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Cardinal", package: "cardinal"),
            ]
        ),
        .testTarget(
            name: "Kernel Memory Object Tests",
            dependencies: [
                .target(name: "Kernel Memory Object"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "ISO 9945 C Library", package: "iso-9945", condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Kernel Memory Object Benchmark",
            dependencies: [
                .target(name: "Kernel Memory Object"),
                .product(name: "Benchmark", package: "benchmark", condition: .when(traits: ["Benchmark"])),
            ]
        ),
        .testTarget(
            name: "Kernel Memory Object Benchmark Tests",
            dependencies: [
                .target(name: "Kernel Memory Object Benchmark"),
                .target(name: "Kernel Memory Object"),
                .product(name: "Benchmark", package: "benchmark", condition: .when(traits: ["Benchmark"])),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Kernel UUID",
            dependencies: [
                .target(name: "Kernel"),
                .product(name: "Random", package: "random", condition: .when(traits: ["RFC9562"])),
                .product(name: "IETF RFC 9562", package: "ietf-rfc-9562", condition: .when(traits: ["RFC9562"])),
            ]
        ),
        .testTarget(
            name: "Kernel UUID Tests",
            dependencies: [
                .target(name: "Kernel UUID")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
