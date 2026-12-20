#if !os(Windows)

    import Error
    import Kernel_Test_Support
    import Path
    import Tagged
    import Testing

    @testable import Kernel
    import Kernel_File

    enum `Kernel.File.Direct Tests` {}

    extension `Kernel.File.Direct Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct Tests`.Test.Unit {
        @Test
        func `Direct namespace exists`() {
            _ = POSIX.Kernel.File.Direct.self
        }

        @Test
        func `Direct is an enum`() {
            let _: POSIX.Kernel.File.Direct.Type = POSIX.Kernel.File.Direct.self
        }
    }

    extension `Kernel.File.Direct Tests`.Test.Unit {
        @Test
        func `Direct.Capability type exists`() {
            let _: POSIX.Kernel.File.Direct.Capability.Type = POSIX.Kernel.File.Direct.Capability.self
        }

        @Test
        func `Direct.Mode type exists`() {
            let _: POSIX.Kernel.File.Direct.Mode.Type = POSIX.Kernel.File.Direct.Mode.self
        }

        @Test
        func `Direct.Requirements type exists`() {
            let _: POSIX.Kernel.File.Direct.Requirements.Type = POSIX.Kernel.File.Direct.Requirements.self
        }

        @Test
        func `Direct.Error type exists`() {
            let _: POSIX.Kernel.File.Direct.Error.Type = POSIX.Kernel.File.Direct.Error.self
        }
    }

    extension `Kernel.File.Direct Tests`.Test.Unit {
        @Test
        func `direct mode resolved is equatable`() {
            #expect(POSIX.Kernel.File.Direct.Mode.Resolved.buffered == .buffered)
            #expect(POSIX.Kernel.File.Direct.Mode.Resolved.direct == .direct)
            #expect(POSIX.Kernel.File.Direct.Mode.Resolved.uncached == .uncached)
            #expect(POSIX.Kernel.File.Direct.Mode.Resolved.buffered != .direct)
        }

        @Test
        func `requirements known case`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let requirements = POSIX.Kernel.File.Direct.Requirements.known(alignment)

            if case .known(let a) = requirements {
                #expect(a.buffer.required == .`4096`)
            } else {
                Issue.record("Expected .known case")
            }
        }

        @Test
        func `requirements unknown case`() {
            let requirements = POSIX.Kernel.File.Direct.Requirements.unknown(reason: .platformUnsupported)

            if case .unknown(let reason) = requirements {
                #expect(reason == .platformUnsupported)
            } else {
                Issue.record("Expected .unknown case")
            }
        }
    }

#endif
