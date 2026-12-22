#if os(Linux) && !DEBUG
    import Benchmark
    import Kernel_Event
    import Testing

    extension Allocations {

        @Test
        func `POSIX.Kernel.Event.Source.epoll(maximum:)`() {
            Self.record("POSIX.Kernel.Event.Source.epoll(maximum:)", expected: 6) {
                do { Benchmark.consume(try POSIX.Kernel.Event.Source.epoll()) } catch { return }
            }
        }
    }
#endif
