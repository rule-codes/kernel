import Kernel_File
import Kernel_Test_Support
import String_Standard_Library_Integration
import Testing

@testable import Kernel

enum `Kernel.File.Copy Tests` {}

extension `Kernel.File.Copy Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

#if !os(Windows)

    extension `Kernel.File.Copy Tests`.Test.`Edge Case` {
        @Test func `Path scope rejects a target string containing an interior NUL byte`() {
            let targetWithNUL = "/tmp/before\0after"

            #expect(throws: (any Swift.Error).self) {
                try Path.scope(targetWithNUL) { (_: borrowing Path.Borrowed) in }
            }
        }
    }

    extension `Kernel.File.Copy Tests`.Test.Unit {
        @Test(.timeLimit(.minutes(1)))
        func `copying a symlink with followSymlinks false recreates the link at the destination`()
            throws
        {
            let target = Kernel.Temporary.path(prefix: "kernel-copy-symlink-target")
            let source = Kernel.Temporary.path(prefix: "kernel-copy-symlink-src")
            let destination = Kernel.Temporary.path(prefix: "kernel-copy-symlink-dst")

            try Path.scope(target, source) { targetPath, sourcePath in
                try Kernel.Link.Symbolic.create(target: targetPath, at: sourcePath)
            }
            defer { Kernel.Temporary.remove(source) }

            try Path.scope(source, destination) { sourcePath, destinationPath in
                try Kernel.File.Copy.copy(
                    from: sourcePath,
                    to: destinationPath,
                    options: .init(overwrite: false, attributes: false, followSymlinks: false)
                )
            }
            defer { Kernel.Temporary.remove(destination) }

            let readBackTarget = try Path.scope(destination) { destinationPath in
                Swift.String(try Kernel.Link.Symbolic.target(at: destinationPath))
            }

            #expect(readBackTarget == target)
        }

        @Test(.timeLimit(.minutes(1)))
        func
            `copying a symlink to a destination whose parent does not exist throws instead of silently succeeding`()
            throws
        {
            let target = Kernel.Temporary.path(prefix: "kernel-copy-symlink-target")
            let source = Kernel.Temporary.path(prefix: "kernel-copy-symlink-src")
            let destination =
                Kernel.Temporary.directory
                + "/kernel-copy-symlink-missing-parent-\(Int.random(in: 0..<Int.max))/dst"

            try Path.scope(target, source) { targetPath, sourcePath in
                try Kernel.Link.Symbolic.create(target: targetPath, at: sourcePath)
            }
            defer { Kernel.Temporary.remove(source) }

            typealias E = Path.String.Error<Kernel.File.Copy.Error>

            expect(
                thrown: { (error: E) in
                    #expect(error.body != nil)
                },
                from: { () throws(E) in
                    try Path.scope(source, destination) {
                        sourcePath,
                        destinationPath throws(Kernel.File.Copy.Error) in
                        try Kernel.File.Copy.copy(
                            from: sourcePath,
                            to: destinationPath,
                            options: .init(
                                overwrite: false,
                                attributes: false,
                                followSymlinks: false
                            )
                        )
                    }
                }
            )

            let destinationExists =
                Kernel.Temporary.exists(destination)
            #expect(!destinationExists)
        }
    }

#endif
