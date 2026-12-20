#if !os(Windows)

    import Testing

    @testable import Kernel_Completion

    enum `Kernel.Completion.Capabilities Tests` {}

    extension `Kernel.Completion.Capabilities Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Completion.Capabilities Tests`.Test.Unit {
        @Test
        func `default init has all capabilities false`() {
            let caps = POSIX.Kernel.Completion.Capabilities()
            #expect(!caps.multishot)
            #expect(!caps.buffers.provided)
        }

        @Test
        func `init with explicit values`() {
            let caps = POSIX.Kernel.Completion.Capabilities(
                multishot: true,
                buffers: .init(provided: true)
            )
            #expect(caps.multishot)
            #expect(caps.buffers.provided)
        }

        @Test
        func `partial capabilities`() {
            let caps = POSIX.Kernel.Completion.Capabilities(
                multishot: true,
                buffers: .init(provided: false)
            )
            #expect(caps.multishot)
            #expect(!caps.buffers.provided)
        }

        @Test
        func `capabilities is sendable`() {
            let caps = POSIX.Kernel.Completion.Capabilities()
            let _: any Sendable = caps
        }
    }

#endif
