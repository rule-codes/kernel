#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Mode Tests` {}

    extension `Kernel.File.Direct.Mode Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
        @Test
        func `direct case exists`() {
            let mode = POSIX.Kernel.File.Direct.Mode.direct
            if case .direct = mode {
            } else {
                Issue.record("Expected .direct case")
            }
        }

        @Test
        func `uncached case exists`() {
            let mode = POSIX.Kernel.File.Direct.Mode.uncached
            if case .uncached = mode {
            } else {
                Issue.record("Expected .uncached case")
            }
        }

        @Test
        func `buffered case exists`() {
            let mode = POSIX.Kernel.File.Direct.Mode.buffered
            if case .buffered = mode {
            } else {
                Issue.record("Expected .buffered case")
            }
        }

        @Test
        func `auto case exists`() {
            let mode = POSIX.Kernel.File.Direct.Mode.auto(policy: .fallbackToBuffered)
            if case .auto = mode {
            } else {
                Issue.record("Expected .auto case")
            }
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
        @Test
        func `Mode is Sendable`() {
            let mode: any Sendable = POSIX.Kernel.File.Direct.Mode.buffered
            #expect(mode is POSIX.Kernel.File.Direct.Mode)
        }

        @Test
        func `Mode is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Mode.buffered
            let b = POSIX.Kernel.File.Direct.Mode.buffered
            let c = POSIX.Kernel.File.Direct.Mode.direct
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
        @Test
        func `Mode.Policy type exists`() {
            let _: POSIX.Kernel.File.Direct.Mode.Policy.Type = POSIX.Kernel.File.Direct.Mode.Policy.self
        }

        @Test
        func `Mode.Resolved type exists`() {
            let _: POSIX.Kernel.File.Direct.Mode.Resolved.Type = POSIX.Kernel.File.Direct.Mode.Resolved.self
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.`Edge Case` {
        @Test
        func `all simple cases are distinct`() {
            let cases: [POSIX.Kernel.File.Direct.Mode] = [
                .direct,
                .uncached,
                .buffered,
            ]

            for i in (0..<cases.count) {
                for j in ((i + 1)..<cases.count) {
                    #expect(cases[i] != cases[j])
                }
            }
        }

        @Test
        func `auto with different policies are distinct`() {
            let fallback = POSIX.Kernel.File.Direct.Mode.auto(policy: .fallbackToBuffered)
            let error = POSIX.Kernel.File.Direct.Mode.auto(policy: .errorOnViolation)
            #expect(fallback != error)
        }
    }

    #if !canImport(Darwin)
        extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
            @Test
            func `a mode resolves by what is known of the file's alignment`() throws {
                typealias Mode = POSIX.Kernel.File.Direct.Mode
                let known = POSIX.Kernel.File.Direct.Requirements(uniformAlignment: .`512`)
                let unknown = POSIX.Kernel.File.Direct.Requirements.unknown(reason: .sectorSizeUndetermined)
                #expect(try Mode.direct.resolve(given: known) == .direct)
                #expect(throws: POSIX.Kernel.File.Direct.Error.notSupported) { try Mode.direct.resolve(given: unknown) }
                #expect(throws: POSIX.Kernel.File.Direct.Error.notSupported) { try Mode.uncached.resolve(given: known) }
                #expect(try Mode.buffered.resolve(given: known) == .buffered)
                #expect(try Mode.auto(policy: .errorOnViolation).resolve(given: known) == .direct)
                #expect(try Mode.auto(policy: .fallbackToBuffered).resolve(given: unknown) == .buffered)
                #expect(throws: POSIX.Kernel.File.Direct.Error.notSupported) {
                    try Mode.auto(policy: .errorOnViolation).resolve(given: unknown)
                }
            }
        }
    #endif

    #if canImport(Darwin)
        extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
            @Test
            func `uncached resolves to F_NOCACHE on every Darwin platform per fcntl(2)`() throws {
                let resolved = try POSIX.Kernel.File.Direct.Mode.uncached.resolve(
                    given: .unknown(reason: .platformUnsupported)
                )
                #expect(resolved == .uncached)
            }
        }
    #endif

#endif
