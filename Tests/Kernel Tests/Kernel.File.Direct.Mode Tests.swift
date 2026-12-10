#if !os(Windows)

    import Kernel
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
            let mode = Kernel.File.Direct.Mode.direct
            if case .direct = mode {
            } else {
                Issue.record("Expected .direct case")
            }
        }

        @Test
        func `uncached case exists`() {
            let mode = Kernel.File.Direct.Mode.uncached
            if case .uncached = mode {
            } else {
                Issue.record("Expected .uncached case")
            }
        }

        @Test
        func `buffered case exists`() {
            let mode = Kernel.File.Direct.Mode.buffered
            if case .buffered = mode {
            } else {
                Issue.record("Expected .buffered case")
            }
        }

        @Test
        func `auto case exists`() {
            let mode = Kernel.File.Direct.Mode.auto(policy: .fallbackToBuffered)
            if case .auto = mode {
            } else {
                Issue.record("Expected .auto case")
            }
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
        @Test
        func `Mode is Sendable`() {
            let mode: any Sendable = Kernel.File.Direct.Mode.buffered
            #expect(mode is Kernel.File.Direct.Mode)
        }

        @Test
        func `Mode is Equatable`() {
            let a = Kernel.File.Direct.Mode.buffered
            let b = Kernel.File.Direct.Mode.buffered
            let c = Kernel.File.Direct.Mode.direct
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
        @Test
        func `Mode.Policy type exists`() {
            let _: Kernel.File.Direct.Mode.Policy.Type = Kernel.File.Direct.Mode.Policy.self
        }

        @Test
        func `Mode.Resolved type exists`() {
            let _: Kernel.File.Direct.Mode.Resolved.Type = Kernel.File.Direct.Mode.Resolved.self
        }
    }

    extension `Kernel.File.Direct.Mode Tests`.Test.`Edge Case` {
        @Test
        func `all simple cases are distinct`() {
            let cases: [Kernel.File.Direct.Mode] = [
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
            let fallback = Kernel.File.Direct.Mode.auto(policy: .fallbackToBuffered)
            let error = Kernel.File.Direct.Mode.auto(policy: .errorOnViolation)
            #expect(fallback != error)
        }
    }

    #if canImport(Darwin)
        extension `Kernel.File.Direct.Mode Tests`.Test.Unit {
            @Test
            func `uncached resolves to F_NOCACHE on every Darwin platform per fcntl(2)`() throws {
                let resolved = try Kernel.File.Direct.Mode.uncached.resolve(
                    given: .unknown(reason: .platformUnsupported)
                )
                #expect(resolved == .uncached)
            }
        }
    #endif

#endif
