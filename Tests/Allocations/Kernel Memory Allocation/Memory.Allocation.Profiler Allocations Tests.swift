#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Memory_Allocation
    import Testing

    extension Allocations {

        @Test
        func `Memory.Allocation.Profiler.profile(_:)`() {
            let profiler = Memory.Allocation.Profiler()
            Self.record("Memory.Allocation.Profiler.profile(_: () throws(E) -> T)", expected: 1) {
                Benchmark.consume(profiler.profile { 1 })
            }
        }

        @Test
        func `Memory.Allocation.Profiler.profile(_:) async`() {
            let profiler = Memory.Allocation.Profiler()
            Self.record("Memory.Allocation.Profiler.profile(_: () async throws(E) -> T)", expected: 1) {
                Benchmark.consume(await profiler.profile { () async in 1 })
            }
        }
    }
#endif
