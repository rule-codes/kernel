#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Mode.Policy Tests` {}

    extension `Kernel.File.Direct.Mode.Policy Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Mode.Policy Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Mode.Policy Tests`.Test.Unit {
        @Test
        func `fallbackToBuffered case exists`() {
            let policy = POSIX.Kernel.File.Direct.Mode.Policy.fallbackToBuffered
            if case .fallbackToBuffered = policy {

            } else {
                Issue.record("Expected .fallbackToBuffered case")
            }
        }

        @Test
        func `errorOnViolation case exists`() {
            let policy = POSIX.Kernel.File.Direct.Mode.Policy.errorOnViolation
            if case .errorOnViolation = policy {

            } else {
                Issue.record("Expected .errorOnViolation case")
            }
        }
    }

    extension `Kernel.File.Direct.Mode.Policy Tests`.Test.Unit {
        @Test
        func `Policy is Sendable`() {
            let policy: any Sendable = POSIX.Kernel.File.Direct.Mode.Policy.fallbackToBuffered
            #expect(policy is POSIX.Kernel.File.Direct.Mode.Policy)
        }

        @Test
        func `Policy is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Mode.Policy.fallbackToBuffered
            let b = POSIX.Kernel.File.Direct.Mode.Policy.fallbackToBuffered
            let c = POSIX.Kernel.File.Direct.Mode.Policy.errorOnViolation
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Mode.Policy Tests`.Test.`Edge Case` {
        @Test
        func `all policies are distinct`() {
            let fallback = POSIX.Kernel.File.Direct.Mode.Policy.fallbackToBuffered
            let error = POSIX.Kernel.File.Direct.Mode.Policy.errorOnViolation
            #expect(fallback != error)
        }
    }

#endif
