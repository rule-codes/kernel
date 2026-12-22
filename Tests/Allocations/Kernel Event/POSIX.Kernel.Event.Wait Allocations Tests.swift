#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Event
    import Testing

    extension Allocations {

        @Test
        func `POSIX.Kernel.Event.Wait.init()`() {
            Self.record("POSIX.Kernel.Event.Wait.init()", expected: 2) {
                do { Benchmark.consume(try POSIX.Kernel.Event.Wait()) } catch { return }
            }
        }
    }
#endif
