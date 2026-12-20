#if !os(Windows)

    import Kernel
    import Kernel_File
    import Kernel_Test_Support
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Error Tests` {}

    extension `Kernel.File.Direct.Error Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Error Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Error Tests`.Test.Unit {
        @Test
        func `notSupported case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.notSupported
            if case .notSupported = error {
            } else {
                Issue.record("Expected .notSupported case")
            }
        }

        @Test
        func `misalignedBuffer case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.misalignedBuffer(address: 123, required: .`4096`)
            if case .misalignedBuffer = error {
            } else {
                Issue.record("Expected .misalignedBuffer case")
            }
        }

        @Test
        func `misalignedOffset case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.misalignedOffset(offset: 100, required: .`4096`)
            if case .misalignedOffset = error {
            } else {
                Issue.record("Expected .misalignedOffset case")
            }
        }

        @Test
        func `invalidLength case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.invalidLength(length: 1000, requiredMultiple: .`4096`)
            if case .invalidLength = error {
            } else {
                Issue.record("Expected .invalidLength case")
            }
        }

        @Test
        func `modeChange case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.modeChange
            if case .modeChange = error {
            } else {
                Issue.record("Expected .modeChange case")
            }
        }

        @Test
        func `invalidHandle case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.invalidHandle
            if case .invalidHandle = error {
            } else {
                Issue.record("Expected .invalidHandle case")
            }
        }

        @Test
        func `platform case exists`() {
            let error = POSIX.Kernel.File.Direct.Error.platform(code: .posix(1), operation: .open)
            if case .platform = error {
            } else {
                Issue.record("Expected .platform case")
            }
        }
    }

    extension `Kernel.File.Direct.Error Tests`.Test.Unit {
        @Test
        func `notSupported description`() {
            let error = POSIX.Kernel.File.Direct.Error.notSupported
            #expect(error.description == "Direct I/O not supported")
        }

        @Test
        func `modeChange description`() {
            let error = POSIX.Kernel.File.Direct.Error.modeChange
            #expect(error.description == "Failed to change cache mode")
        }

        @Test
        func `invalidHandle description`() {
            let error = POSIX.Kernel.File.Direct.Error.invalidHandle
            #expect(error.description == "Invalid file handle")
        }

        @Test
        func `misalignedBuffer description includes address`() {
            let error = POSIX.Kernel.File.Direct.Error.misalignedBuffer(address: 123, required: .`4096`)
            #expect(error.description.contains("Buffer address"))
            #expect(error.description.contains("4096"))
        }

        @Test
        func `misalignedOffset description includes offset`() {
            let error = POSIX.Kernel.File.Direct.Error.misalignedOffset(offset: 100, required: .`4096`)
            #expect(error.description.contains("File offset"))
            #expect(error.description.contains("100"))
        }

        @Test
        func `invalidLength description includes length`() {
            let error = POSIX.Kernel.File.Direct.Error.invalidLength(length: 1000, requiredMultiple: .`4096`)
            #expect(error.description.contains("Length"))
            #expect(error.description.contains("1000"))
        }
    }

    extension `Kernel.File.Direct.Error Tests`.Test.Unit {
        @Test
        func `Error conforms to Swift.Error`() {
            let error: any Swift.Error = POSIX.Kernel.File.Direct.Error.notSupported
            #expect(error is POSIX.Kernel.File.Direct.Error)
        }

        @Test
        func `Error is Sendable`() {
            let error: any Sendable = POSIX.Kernel.File.Direct.Error.notSupported
            #expect(error is POSIX.Kernel.File.Direct.Error)
        }

        @Test
        func `Error is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Error.notSupported
            let b = POSIX.Kernel.File.Direct.Error.notSupported
            let c = POSIX.Kernel.File.Direct.Error.modeChange
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Error Tests`.Test.Unit {
        @Test
        func `Operation type exists`() {
            let _: POSIX.Kernel.File.Direct.Error.Operation.Type = POSIX.Kernel.File.Direct.Error.Operation.self
        }

        @Test
        func `Syscall type exists`() {
            let _: POSIX.Kernel.File.Direct.Error.Syscall.Type = POSIX.Kernel.File.Direct.Error.Syscall.self
        }
    }

    extension `Kernel.File.Direct.Error Tests`.Test.`Edge Case` {
        @Test
        func `all simple cases are distinct`() {
            let cases: [POSIX.Kernel.File.Direct.Error] = [
                .notSupported,
                .modeChange,
                .invalidHandle,
            ]

            for i in (0..<cases.count) {
                for j in ((i + 1)..<cases.count) {
                    #expect(cases[i] != cases[j])
                }
            }
        }

        @Test
        func `misalignedBuffer errors with different addresses are distinct`() {
            let error1 = POSIX.Kernel.File.Direct.Error.misalignedBuffer(address: 100, required: .`4096`)
            let error2 = POSIX.Kernel.File.Direct.Error.misalignedBuffer(address: 200, required: .`4096`)
            #expect(error1 != error2)
        }

        @Test
        func `all descriptions are non-empty`() {
            let cases: [POSIX.Kernel.File.Direct.Error] = [
                .notSupported,
                .misalignedBuffer(address: 123, required: .`4096`),
                .misalignedOffset(offset: 100, required: .`4096`),
                .invalidLength(length: 1000, requiredMultiple: .`4096`),
                .modeChange,
                .invalidHandle,
                .platform(code: .posix(1), operation: .open),
            ]

            for error in cases {
                #expect(!error.description.isEmpty)
            }
        }
    }

    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        #if canImport(Darwin)
            import Darwin
        #elseif canImport(Glibc)
            import Glibc
        #elseif canImport(Musl)
            import Musl
        #endif

        extension `Kernel.File.Direct.Error Tests`.Test.`Edge Case` {
            @Test
            func `alignment violation reports EINVAL per open(2) O_DIRECT and POSIX.1-2024 read`() {
                let error = POSIX.Kernel.File.Direct.Error(from: .alignmentViolation(operation: .read))
                #expect(error == .platform(code: .posix(EINVAL), operation: .read))
            }

            @Test
            func `no mapping fabricates errno -1`() {
                let error = POSIX.Kernel.File.Direct.Error(from: .alignmentViolation(operation: .write))
                #expect(error != .platform(code: .posix(-1), operation: .write))
            }
        }
    #endif

#endif
