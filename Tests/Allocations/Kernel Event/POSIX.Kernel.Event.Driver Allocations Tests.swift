#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Event
    import Testing

    extension Allocations {

        @Test
        func `POSIX.Kernel.Event.Driver.init(add:modify:remove:arm:poll:close:timer:)`() {
            Self.record("POSIX.Kernel.Event.Driver.init(add:modify:remove:arm:poll:close:timer:)", expected: 2) {
                Benchmark.consume(
                    POSIX.Kernel.Event.Driver(
                        add: { _, _, _, _ in },
                        modify: { _, _, _, _, _ in },
                        remove: { _, _, _ in },
                        arm: { _, _, _ in },
                        poll: { _, _ in 0 },
                        close: {}
                    )
                )
            }
        }
    }
#endif
