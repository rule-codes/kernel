import Kernel
import Kernel_File
import Kernel_Test_Support
import Testing

enum `Kernel.File.Flush Tests` {}

extension `Kernel.File.Flush Tests` {
    @Suite
    struct Test {
    }
}

extension `Kernel.File.Flush Tests`.Test {
    @Suite struct Flush {}

    @Suite struct `Data` {}

    @Suite struct `Directory` {}
}

#if !os(Windows)

    extension `Kernel.File.Flush Tests`.Test.Flush {
        @Test(.timeLimit(.minutes(1)))
        func `flush(_:) on a fresh tmp file succeeds on every platform`() throws {
            try Kernel.File.Test.scope(prefix: "flush-smoke") { _, fd in

                try Kernel.File.Flush.flush(fd)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `full(_:) on a fresh tmp file succeeds on every platform`() throws {
            try Kernel.File.Test.scope(prefix: "flush-full") { _, fd in

                try Kernel.File.Flush.full(fd)
            }
        }
    }

#endif

#if !os(Windows)

    extension `Kernel.File.Flush Tests`.Test.Data {
        @Test(.timeLimit(.minutes(1)))
        func `data(_:) on a fresh tmp file succeeds on every platform`() throws {
            try Kernel.File.Test.scope(prefix: "flush-data") { _, fd in

                try Kernel.File.Flush.data(fd)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `data(_:) of no file is refused`() {
            #expect(throws: Kernel.File.Flush.Error.self) { try Kernel.File.Flush.data(.invalid) }
        }
    }

#endif

extension `Kernel.File.Flush Tests`.Test.Directory {
    @Test(.timeLimit(.minutes(1)))
    func `directory(path:) on the system temp directory succeeds (POSIX) / no-ops (Windows)`()
        throws
    {
        let tempDir = Kernel.Temporary.directory
        try Path.scope(tempDir) { dirPath in

            try Kernel.File.Flush.directory(path: dirPath)
        }
    }
}
