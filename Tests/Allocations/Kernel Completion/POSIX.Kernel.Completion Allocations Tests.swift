#if os(Linux) && !DEBUG
    import Benchmark
    import Kernel_Completion
    import Testing

    extension Allocations {

        @Test
        func `POSIX.Kernel.Completion.platform()`() {
            Self.record("POSIX.Kernel.Completion.platform()", expected: 4) {
                do { Benchmark.consume(try POSIX.Kernel.Completion.platform()) } catch { return }
            }
        }

        @Test
        func `POSIX.Kernel.Completion.iouring(entries:)`() {
            Self.record("POSIX.Kernel.Completion.iouring(entries:)", expected: 4) {
                do { Benchmark.consume(try POSIX.Kernel.Completion.iouring()) } catch { return }
            }
        }
    }
#endif
