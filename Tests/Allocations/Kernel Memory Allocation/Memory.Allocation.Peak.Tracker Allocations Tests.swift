#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Memory_Allocation
    import Testing

    extension Allocations {

        @Test
        func `Memory.Allocation.Peak.Tracker.sample()`() {
            let tracker = Memory.Allocation.Peak.Tracker()
            Self.record("Memory.Allocation.Peak.Tracker.sample()", expected: 1) {
                Benchmark.consume(tracker.sample())
            }
        }

        @Test
        func `Memory.Allocation.Peak.Tracker.track(_:)`() {
            Self.record("Memory.Allocation.Peak.Tracker.track(_: (Memory.Allocation.Peak.Tracker) throws(E) -> T)", expected: 1) {
                Benchmark.consume(Memory.Allocation.Peak.Tracker.track { _ in 1 })
            }
        }

        @Test
        func `Memory.Allocation.Peak.Tracker.track(_:) async`() {
            Self.record("Memory.Allocation.Peak.Tracker.track(_: (Memory.Allocation.Peak.Tracker) async throws(E) -> T)", expected: 1) {
                Benchmark.consume(await Memory.Allocation.Peak.Tracker.track { _ async in 1 })
            }
        }
    }
#endif
