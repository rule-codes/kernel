#if !os(Windows)

    import Kernel
    import Kernel_File
    import Testing

    #if canImport(Darwin)
        import Darwin
    #elseif canImport(Glibc)
        import Glibc
    #elseif os(Windows)
        import WinSDK
    #endif

    #if !os(Windows)

        private func makeTempFile(prefix: Swift.String, content: Swift.String) -> Swift.String {
            let path = "/tmp/\(prefix)-\(getpid())-\(Int.random(in: 0..<Int.max))"
            let fd = unsafe open(path, O_CREAT | O_WRONLY, 0o644)
            guard fd >= 0 else { return path }
            defer { close(fd) }

            _ = content.withCString { ptr in
                unsafe write(fd, ptr, content.count)
            }

            return path
        }

        private func removeTempFile(_ path: Swift.String) {
            _ = path.withCString { unsafe unlink($0) }
        }
    #endif

    enum `Kernel.File.Open.Configuration Tests` {}

    extension `Kernel.File.Open.Configuration Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Open.Configuration Tests`.Test.Unit {

        @Test
        func `default configuration`() {
            let config = POSIX.Kernel.File.Open.Configuration()

            #expect(config.mode == .read)
            #expect(config.create == false)
            #expect(config.truncate == false)
            #expect(config.cache == .buffered)
        }

        @Test
        func `configuration with mode`() {
            let readConfig = POSIX.Kernel.File.Open.Configuration(mode: .read)
            let writeConfig = POSIX.Kernel.File.Open.Configuration(mode: .write)
            let readWriteConfig = POSIX.Kernel.File.Open.Configuration(mode: .readWrite)

            #expect(readConfig.mode == .read)
            #expect(writeConfig.mode == .write)
            #expect(readWriteConfig.mode == .readWrite)
        }

        @Test
        func `configuration cache modes`() {
            var config = POSIX.Kernel.File.Open.Configuration()

            config.cache = .buffered
            #expect(config.cache == .buffered)

            config.cache = .auto(policy: .fallbackToBuffered)
            #expect(config.cache == .auto(policy: .fallbackToBuffered))
        }
    }

    #if !os(Windows)
        extension POSIX.Kernel.File {
            @Suite
            struct Test {
                @Suite struct Integration {}
            }
        }

        extension POSIX.Kernel.File.Test.Integration {

            @Test(.timeLimit(.minutes(1)))
            func `open and close file with buffered mode`() throws {
                let content = "Hello, World!"
                let pathString = makeTempFile(prefix: "handle-test", content: content)
                defer { removeTempFile(pathString) }

                try Path.scope(pathString) { path in
                    let config = POSIX.Kernel.File.Open.Configuration(mode: .read)
                    let handle = try POSIX.Kernel.File.open(path, configuration: config)

                    #expect(handle.direct == .buffered)

                }
            }

            @Test(.timeLimit(.minutes(1)))
            func `open with .direct the platform cannot honour throws ENOTSUP`() throws {
                let pathString = makeTempFile(prefix: "handle-direct", content: "Direct test")
                defer { removeTempFile(pathString) }

                var config = POSIX.Kernel.File.Open.Configuration(mode: .read)
                config.cache = .direct

                let failure = try Path.scope(pathString) { path -> POSIX.Kernel.File.Open.Error? in
                    do throws(POSIX.Kernel.File.Open.Error) {
                        _ = try POSIX.Kernel.File.open(path, configuration: config)
                        return nil
                    } catch {
                        return error
                    }
                }
                #expect(failure == .platform(Error::Error(code: .ENOTSUP)))
            }

            #if os(Linux)
                @Test(.timeLimit(.minutes(1)))
                func `open with .auto(.errorOnViolation) and unknown alignment throws ENOTSUP`() throws {
                    let pathString = makeTempFile(prefix: "handle-strict", content: "Strict test")
                    defer { removeTempFile(pathString) }

                    var config = POSIX.Kernel.File.Open.Configuration(mode: .read)
                    config.cache = .auto(policy: .errorOnViolation)

                    let failure = try Path.scope(pathString) { path -> POSIX.Kernel.File.Open.Error? in
                        do throws(POSIX.Kernel.File.Open.Error) {
                            _ = try POSIX.Kernel.File.open(path, configuration: config)
                            return nil
                        } catch {
                            return error
                        }
                    }
                    #expect(failure == .platform(Error::Error(code: .ENOTSUP)))
                }
            #endif

            @Test(.timeLimit(.minutes(1)))
            func `open with .auto(.fallbackToBuffered) succeeds`() throws {
                let content = "Auto fallback test"
                let pathString = makeTempFile(prefix: "handle-auto", content: content)
                defer { removeTempFile(pathString) }

                var config = POSIX.Kernel.File.Open.Configuration(mode: .read)
                config.cache = .auto(policy: .fallbackToBuffered)

                try Path.scope(pathString) { path in
                    let handle = try POSIX.Kernel.File.open(path, configuration: config)

                    #if os(macOS)
                        #expect(handle.direct == .uncached)
                    #else
                        #expect(handle.direct == .buffered)
                    #endif
                }
            }
        }
    #endif

#endif
