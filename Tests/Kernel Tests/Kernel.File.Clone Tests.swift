#if !os(Windows)

    import Kernel
    import Kernel_Test_Support
    import Testing

    #if os(Linux)
        @testable import Kernel_File
    #endif

    #if canImport(Darwin)
        import Darwin
    #elseif canImport(Glibc)
        import Glibc
    #elseif os(Windows)
        import WinSDK
    #endif

    #if !os(Windows)

        private func createTempFile(prefix: Swift.String, content: Swift.String) -> Swift.String {
            let path = "/tmp/\(prefix)-\(getpid())-\(Int.random(in: 0..<Int.max))"
            let fd = unsafe open(path, O_CREAT | O_WRONLY, 0o644)
            guard fd >= 0 else { return path }
            defer { close(fd) }

            _ = content.withCString { ptr in
                unsafe write(fd, ptr, content.count)
            }

            return path
        }

        private func readFileContent(_ path: Swift.String) -> Swift.String? {
            let fd = unsafe open(path, O_RDONLY)
            guard fd >= 0 else { return nil }
            defer { close(fd) }

            var buffer = [UInt8](repeating: 0, count: 4096)
            let bytesRead = unsafe read(fd, &buffer, buffer.count)
            guard bytesRead > 0 else { return nil }

            return Swift.String(decoding: buffer[..<bytesRead], as: UTF8.self)
        }

        private func cleanup(_ path: Swift.String) {
            _ = path.withCString { unsafe unlink($0) }
        }
    #endif

    enum `Kernel.File.Clone Tests` {}

    extension `Kernel.File.Clone Tests` {
        @Suite
        struct Test {
            @Suite(.timeLimit(.minutes(1))) struct Unit {}
            @Suite(.timeLimit(.minutes(1))) struct `Edge Case` {}
        }
    }

    extension `Kernel.File.Clone Tests`.Test.Unit {

        @Test
        func `Capability enum values`() {
            let reflink = POSIX.Kernel.File.Clone.Capability.reflink
            let none = POSIX.Kernel.File.Clone.Capability.none

            #expect(reflink != none)
            #expect(reflink == .reflink)
            #expect(none == .none)
        }

        @Test
        func `Behavior enum values`() {
            let reflinkOrFail = POSIX.Kernel.File.Clone.Behavior.reflinkOrFail
            let reflinkOrCopy = POSIX.Kernel.File.Clone.Behavior.reflinkOrCopy
            let copyOnly = POSIX.Kernel.File.Clone.Behavior.copyOnly

            #expect(reflinkOrFail != reflinkOrCopy)
            #expect(reflinkOrCopy != copyOnly)
            #expect(reflinkOrFail != copyOnly)
        }

        @Test
        func `Result enum values`() {
            let reflinked = POSIX.Kernel.File.Clone.Result.reflinked
            let copied = POSIX.Kernel.File.Clone.Result.copied

            #expect(reflinked != copied)
        }

        @Test
        func `types are Sendable`() {
            let cap: POSIX.Kernel.File.Clone.Capability = .reflink
            let behavior: POSIX.Kernel.File.Clone.Behavior = .reflinkOrCopy
            let result: POSIX.Kernel.File.Clone.Result = .copied

            Task.detached {
                _ = cap
                _ = behavior
                _ = result
            }
        }
    }

    extension `Kernel.File.Clone Tests`.Test.Unit {

        @Test
        func `error descriptions are meaningful`() {
            let errors: [POSIX.Kernel.File.Clone.Error] = [
                .notSupported,
                .crossDevice,
                .sourceNotFound,
                .destinationExists,
                .permissionDenied,
                .isDirectory,
                .platform(code: .posix(42), operation: .copy),
            ]

            for error in errors {
                let description = error.description
                #expect(!description.isEmpty)
            }

            #expect(POSIX.Kernel.File.Clone.Error.notSupported.description.contains("not supported"))
            #expect(POSIX.Kernel.File.Clone.Error.crossDevice.description.contains("different"))
        }

        @Test
        func `error is Equatable`() {
            #expect(POSIX.Kernel.File.Clone.Error.notSupported == .notSupported)
            #expect(POSIX.Kernel.File.Clone.Error.crossDevice != .notSupported)

            let p1 = POSIX.Kernel.File.Clone.Error.platform(code: .posix(1), operation: .copy)
            let p2 = POSIX.Kernel.File.Clone.Error.platform(code: .posix(1), operation: .copy)
            let p3 = POSIX.Kernel.File.Clone.Error.platform(code: .posix(2), operation: .copy)

            #expect(p1 == p2)
            #expect(p1 != p3)
        }
    }

    #if os(macOS)
        extension `Kernel.File.Clone Tests`.Test.Unit {
            @Test
            func `probe capability returns valid result`() throws {

                let cap = try Path.scope("/tmp") { path in
                    try Darwin.Kernel.File.Clone.Capability.probe(at: path)
                }

                #expect(cap == .reflink || cap == .none)
            }
        }

        extension `Kernel.File.Clone Tests`.Test.`Edge Case` {
            @Test
            func `probe nonexistent path throws`() {
                typealias E = Path.String.Error<Darwin.Kernel.File.Clone.Error.Syscall>

                expect(
                    thrown: { (error: E) in
                        #expect(error.body != nil)
                    },
                    from: { () throws(E) in
                        _ = try Path.scope("/nonexistent/path/that/does/not/exist") {
                            path throws(Darwin.Kernel.File.Clone.Error.Syscall) in
                            try Darwin.Kernel.File.Clone.Capability.probe(at: path)
                        }
                    }
                )
            }
        }
    #endif

    #if !os(Windows)
        extension `Kernel.File.Clone Tests`.Test.Unit {

            @Test
            func `copyOnly creates independent copy`() throws {
                let content = "Hello, World! This is test content for cloning."
                let source = createTempFile(prefix: "clone-src", content: content)
                let dest = "/tmp/clone-dst-\(getpid())-\(Int.random(in: 0..<Int.max))"

                defer {
                    cleanup(source)
                    cleanup(dest)
                }

                let result = try Path.scope(source) { srcPath in
                    try Path.scope(dest) { dstPath in
                        try POSIX.Kernel.File.Clone.clone(
                            from: srcPath,
                            to: dstPath,
                            behavior: .copyOnly
                        )
                    }
                }

                #expect(result == .copied)

                let readContent = readFileContent(dest)
                #expect(readContent == content)
            }

            @Test
            func `reflinkOrCopy succeeds on APFS`() throws {
                let content = "Test content for reflink or copy"
                let source = createTempFile(prefix: "clone-src", content: content)
                let dest = "/tmp/clone-dst-\(getpid())-\(Int.random(in: 0..<Int.max))"

                defer {
                    cleanup(source)
                    cleanup(dest)
                }

                let result = try Path.scope(source) { srcPath in
                    try Path.scope(dest) { dstPath in
                        try POSIX.Kernel.File.Clone.clone(
                            from: srcPath,
                            to: dstPath,
                            behavior: .reflinkOrCopy
                        )
                    }
                }

                #expect(result == .reflinked || result == .copied)

                let readContent = readFileContent(dest)
                #expect(readContent == content)
            }

            @Test
            func `reflinkOrFail on APFS returns reflinked`() throws {
                let content = "Test content for reflink only"
                let source = createTempFile(prefix: "clone-src", content: content)
                let dest = "/tmp/clone-dst-\(getpid())-\(Int.random(in: 0..<Int.max))"

                defer {
                    cleanup(source)
                    cleanup(dest)
                }

                try Path.scope(source) { srcPath in
                    try Path.scope(dest) { dstPath in
                        do throws(POSIX.Kernel.File.Clone.Error) {
                            let result = try POSIX.Kernel.File.Clone.clone(
                                from: srcPath,
                                to: dstPath,
                                behavior: .reflinkOrFail
                            )
                            #expect(result == .reflinked)
                        } catch {
                            #expect(error == .notSupported)
                        }
                    }
                }
            }

            @Test
            func `clone large file`() throws {

                let size = 1024 * 1024
                let content = Swift.String(repeating: "X", count: size)
                let source = createTempFile(prefix: "clone-large-src", content: content)
                let dest = "/tmp/clone-large-dst-\(getpid())-\(Int.random(in: 0..<Int.max))"

                defer {
                    cleanup(source)
                    cleanup(dest)
                }

                let result = try Path.scope(source) { srcPath in
                    try Path.scope(dest) { dstPath in
                        try POSIX.Kernel.File.Clone.clone(
                            from: srcPath,
                            to: dstPath,
                            behavior: .reflinkOrCopy
                        )
                    }
                }

                #expect(result == .reflinked || result == .copied)

                var statBuf = stat()
                let statResult = dest.withCString { unsafe stat($0, &statBuf) }
                #expect(statResult == 0)
                #expect(Int(statBuf.st_size) == size)
            }

            @Test
            func `clone empty file`() throws {
                let source = createTempFile(prefix: "clone-empty-src", content: "")
                let dest = "/tmp/clone-empty-dst-\(getpid())-\(Int.random(in: 0..<Int.max))"

                defer {
                    cleanup(source)
                    cleanup(dest)
                }

                let result = try Path.scope(source) { srcPath in
                    try Path.scope(dest) { dstPath in
                        try POSIX.Kernel.File.Clone.clone(
                            from: srcPath,
                            to: dstPath,
                            behavior: .copyOnly
                        )
                    }
                }

                #expect(result == .copied)

                var statBuf = stat()
                let statResult = dest.withCString { unsafe stat($0, &statBuf) }
                #expect(statResult == 0)
                #expect(statBuf.st_size == 0)
            }
        }

        extension `Kernel.File.Clone Tests`.Test.`Edge Case` {

            @Test
            func `clone to existing destination fails`() throws {
                let content = "Source content"
                let source = createTempFile(prefix: "clone-src", content: content)
                let dest = createTempFile(prefix: "clone-dst", content: "Existing")

                defer {
                    cleanup(source)
                    cleanup(dest)
                }

                typealias E = Path.String.Error<POSIX.Kernel.File.Clone.Error>

                expect(
                    thrown: { (error: E) in
                        #expect(error.body == .destinationExists)
                    },
                    from: { () throws(E) in
                        _ = try Path.scope(source, dest) {
                            srcPath,
                            dstPath throws(POSIX.Kernel.File.Clone.Error) in
                            try POSIX.Kernel.File.Clone.clone(
                                from: srcPath,
                                to: dstPath,
                                behavior: .copyOnly
                            )
                        }
                    }
                )
            }

            @Test(arguments: [POSIX.Kernel.File.Clone.Behavior.copyOnly, .reflinkOrCopy])
            func `clone refuses a dangling symlink at the destination`(
                behavior: POSIX.Kernel.File.Clone.Behavior
            ) throws {
                let source = createTempFile(prefix: "clone-src", content: "Source content")
                let missing = "/tmp/clone-missing-\(getpid())-\(Int.random(in: 0..<Int.max))"
                let dest = "/tmp/clone-dst-\(getpid())-\(Int.random(in: 0..<Int.max))"
                #expect(unsafe symlink(missing, dest) == 0)

                defer {
                    cleanup(source)
                    cleanup(dest)
                    cleanup(missing)
                }

                typealias E = Path.String.Error<POSIX.Kernel.File.Clone.Error>

                expect(
                    thrown: { (error: E) in
                        #expect(error.body == .destinationExists)
                    },
                    from: { () throws(E) in
                        _ = try Path.scope(source, dest) {
                            srcPath,
                            dstPath throws(POSIX.Kernel.File.Clone.Error) in
                            try POSIX.Kernel.File.Clone.clone(
                                from: srcPath,
                                to: dstPath,
                                behavior: behavior
                            )
                        }
                    }
                )

                var statBuf = stat()
                #expect(missing.withCString { unsafe lstat($0, &statBuf) } != 0)
                #expect(dest.withCString { unsafe lstat($0, &statBuf) } == 0)
                #expect((statBuf.st_mode & S_IFMT) == S_IFLNK)
            }

            @Test
            func `clone from nonexistent source fails`() {
                let source = "/tmp/nonexistent-\(getpid())"
                let dest = "/tmp/clone-dst-\(getpid())"

                typealias E = Path.String.Error<POSIX.Kernel.File.Clone.Error>

                expect(
                    thrown: { (error: E) in
                        #expect(error.body == .sourceNotFound)
                    },
                    from: { () throws(E) in
                        _ = try Path.scope(source, dest) {
                            srcPath,
                            dstPath throws(POSIX.Kernel.File.Clone.Error) in
                            try POSIX.Kernel.File.Clone.clone(
                                from: srcPath,
                                to: dstPath,
                                behavior: .copyOnly
                            )
                        }
                    }
                )
            }
        }
    #endif

    #if os(Linux)
        private func writeRandomFile(_ path: Swift.String, count: Int) -> [UInt8] {
            var generator = SystemRandomNumberGenerator()
            let bytes = (0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) }
            let fd = unsafe open(path, O_CREAT | O_WRONLY | O_TRUNC, 0o644)
            guard fd >= 0 else { return [] }
            defer { close(fd) }
            var written = 0
            while written < bytes.count {
                let result = bytes.withUnsafeBytes { buffer in
                    unsafe write(fd, buffer.baseAddress! + written, buffer.count - written)
                }
                guard result > 0 else { return [] }
                written += result
            }
            return bytes
        }

        private func readFileBytes(_ path: Swift.String) -> [UInt8] {
            let fd = unsafe open(path, O_RDONLY)
            guard fd >= 0 else { return [] }
            defer { close(fd) }
            var bytes: [UInt8] = []
            var buffer = [UInt8](repeating: 0, count: 1 << 16)
            while true {
                let count = unsafe read(fd, &buffer, buffer.count)
                guard count > 0 else { return bytes }
                bytes.append(contentsOf: buffer[..<count])
            }
        }

        private func device(_ path: Swift.String) -> UInt? {
            var statBuf = stat()
            guard path.withCString({ unsafe stat($0, &statBuf) }) == 0 else { return nil }
            return UInt(statBuf.st_dev)
        }

        extension `Kernel.File.Clone Tests`.Test.`Edge Case` {

            @Test(arguments: [EXDEV, ENOSYS, EINVAL, EOPNOTSUPP])
            func `copy reads and writes the bytes when copy_file_range cannot copy`(code: Int32) throws {
                let source = "/tmp/clone-fallback-src-\(getpid())-\(code)"
                let dest = "/tmp/clone-fallback-dst-\(getpid())-\(code)"
                defer {
                    cleanup(source)
                    cleanup(dest)
                }
                let bytes = writeRandomFile(source, count: 3 << 20 + 12_345)
                #expect(bytes.count == 3 << 20 + 12_345)

                try Path.scope(source, dest) {
                    srcPath,
                    dstPath throws(POSIX.Kernel.File.Clone.Error) in
                    try POSIX.Kernel.File.Clone.copy(
                        from: srcPath,
                        to: dstPath,
                        range: { _, _, _ throws(POSIX.Kernel.File.Clone.Error.Syscall) in
                            throw .platform(code: .posix(code), operation: .copyFileRange)
                        }
                    )
                }

                #expect(readFileBytes(dest) == bytes)
            }

            @Test
            func `copy deletes the destination when copy_file_range fails otherwise`() throws {
                let source = "/tmp/clone-failure-src-\(getpid())"
                let dest = "/tmp/clone-failure-dst-\(getpid())"
                defer {
                    cleanup(source)
                    cleanup(dest)
                }
                _ = writeRandomFile(source, count: 4096)

                typealias E = Path.String.Error<POSIX.Kernel.File.Clone.Error>

                expect(
                    thrown: { (error: E) in
                        #expect(error.body == .platform(code: .posix(EIO), operation: .copyFileRange))
                    },
                    from: { () throws(E) in
                        try Path.scope(source, dest) {
                            srcPath,
                            dstPath throws(POSIX.Kernel.File.Clone.Error) in
                            try POSIX.Kernel.File.Clone.copy(
                                from: srcPath,
                                to: dstPath,
                                range: { _, _, _ throws(POSIX.Kernel.File.Clone.Error.Syscall) in
                                    throw .platform(code: .posix(EIO), operation: .copyFileRange)
                                }
                            )
                        }
                    }
                )

                #expect(device(dest) == nil)
            }

            @Test
            func `copy between two file systems succeeds`() throws {
                guard let shm = device("/dev/shm"), let tmp = device("/tmp"), shm != tmp else {
                    return
                }
                let source = "/dev/shm/clone-cross-src-\(getpid())"
                let dest = "/tmp/clone-cross-dst-\(getpid())"
                defer {
                    cleanup(source)
                    cleanup(dest)
                }
                let bytes = writeRandomFile(source, count: 2 << 20 + 777)

                let result = try Path.scope(source, dest) {
                    srcPath,
                    dstPath throws(POSIX.Kernel.File.Clone.Error) in
                    try POSIX.Kernel.File.Clone.clone(
                        from: srcPath,
                        to: dstPath,
                        behavior: .reflinkOrCopy
                    )
                }

                #expect(result == .copied)
                #expect(readFileBytes(dest) == bytes)
            }
        }
    #endif

#endif
