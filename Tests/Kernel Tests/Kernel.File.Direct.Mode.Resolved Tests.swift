#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Mode.Resolved Tests` {}

    extension `Kernel.File.Direct.Mode.Resolved Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Mode.Resolved Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Mode.Resolved Tests`.Test.Unit {
        @Test
        func `direct case exists`() {
            let resolved = POSIX.Kernel.File.Direct.Mode.Resolved.direct
            if case .direct = resolved {
            } else {
                Issue.record("Expected .direct case")
            }
        }

        @Test
        func `uncached case exists`() {
            let resolved = POSIX.Kernel.File.Direct.Mode.Resolved.uncached
            if case .uncached = resolved {
            } else {
                Issue.record("Expected .uncached case")
            }
        }

        @Test
        func `buffered case exists`() {
            let resolved = POSIX.Kernel.File.Direct.Mode.Resolved.buffered
            if case .buffered = resolved {
            } else {
                Issue.record("Expected .buffered case")
            }
        }
    }

    extension `Kernel.File.Direct.Mode.Resolved Tests`.Test.Unit {
        @Test
        func `Resolved is Sendable`() {
            let resolved: any Sendable = POSIX.Kernel.File.Direct.Mode.Resolved.buffered
            #expect(resolved is POSIX.Kernel.File.Direct.Mode.Resolved)
        }

        @Test
        func `Resolved is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Mode.Resolved.buffered
            let b = POSIX.Kernel.File.Direct.Mode.Resolved.buffered
            let c = POSIX.Kernel.File.Direct.Mode.Resolved.direct
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Mode.Resolved Tests`.Test.`Edge Case` {
        @Test
        func `all resolved modes are distinct`() {
            let cases: [POSIX.Kernel.File.Direct.Mode.Resolved] = [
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
    }

#endif
