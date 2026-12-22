#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Event
    import Testing

    extension Allocations {

        @Test
        func `POSIX.Kernel.Event.Source.platform()`() {
            Self.record("POSIX.Kernel.Event.Source.platform()", expected: 6) {
                do { Benchmark.consume(try POSIX.Kernel.Event.Source.platform()) } catch { return }
            }
        }
    }
#endif
