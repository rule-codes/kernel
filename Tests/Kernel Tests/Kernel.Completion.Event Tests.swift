#if !os(Windows)

    import Tagged
    import Testing

    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.Event Tests` {}

    extension `Kernel.Completion.Event Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Completion.Event Tests`.Test.Unit {
        @Test
        func `init with defaults`() {
            let event = POSIX.Kernel.Completion.Event(
                token: .zero,
                result: .init(rawValue: 0)
            )
            #expect(event.token == 0)
            let isSuccess = event.result.isSuccess
            #expect(isSuccess)
            #expect(event.flags == [])
        }

        @Test
        func `init with flags`() {
            let event = POSIX.Kernel.Completion.Event(
                token: .init(42),
                result: .init(rawValue: 100),
                flags: .more
            )
            #expect(event.token == 42)
            #expect(event.result.value == 100)
            let hasMore = event.flags.contains(.more)
            #expect(hasMore)
        }

        @Test
        func `event is sendable`() {
            let event = POSIX.Kernel.Completion.Event(
                token: .zero,
                result: .init(rawValue: 0)
            )
            let _: any Sendable = event
        }
    }

    enum `Kernel.Completion.Event.Flags Tests` {}

    extension `Kernel.Completion.Event.Flags Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Completion.Event.Flags Tests`.Test.Unit {
        @Test
        func `more flag has nonzero rawValue`() {
            let more = POSIX.Kernel.Completion.Event.Options.more
            #expect(more.rawValue != 0)
        }

        @Test
        func `empty flags`() {
            let empty: POSIX.Kernel.Completion.Event.Options = []
            #expect(empty.rawValue == 0)
            let hasMore = empty.contains(.more)
            #expect(!hasMore)
        }
    }

#endif
