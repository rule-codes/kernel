#if !os(Windows)

    import Testing

    @testable import Kernel_Completion

    enum `Kernel.Completion.Error Tests` {}

    extension `Kernel.Completion.Error Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Completion.Error Tests`.Test.Unit {
        @Test
        func `submissionQueueFull is equatable`() {
            let a = POSIX.Kernel.Completion.Error.submissionQueueFull
            let b = POSIX.Kernel.Completion.Error.submissionQueueFull
            #expect(a == b)
        }

        @Test
        func `distinct cases are not equal`() {
            let a = POSIX.Kernel.Completion.Error.submissionQueueFull
            let b = POSIX.Kernel.Completion.Error.invalidDescriptor
            #expect(a != b)
        }

        @Test
        func `error conforms to Swift Error`() {
            let error: any Swift.Error = POSIX.Kernel.Completion.Error.submissionQueueFull
            _ = error
        }

        @Test
        func `error is sendable`() {
            let error = POSIX.Kernel.Completion.Error.invalidDescriptor
            let _: any Sendable = error
        }
    }

#endif
