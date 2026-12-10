#if !os(Windows)

    import Testing

    @testable import Kernel_Completion

    enum `Kernel.Completion Tests` {}

    extension `Kernel.Completion Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Completion Tests`.Test.Unit {
        @Test
        func `completion namespace exists`() {
            _ = POSIX.Kernel.Completion.self
        }

        @Test
        func `token typealias exists`() {
            let _: POSIX.Kernel.Completion.Token.Type = POSIX.Kernel.Completion.Token.self
        }

        @Test
        func `submission typealias count exists`() {
            let _: POSIX.Kernel.Completion.Submission.Count.Type = POSIX.Kernel.Completion.Submission.Count.self
        }

        @Test
        func `event count typealias exists`() {
            let _: POSIX.Kernel.Completion.Event.Count.Type = POSIX.Kernel.Completion.Event.Count.self
        }
    }

#endif
