#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Kernel_Memory_Allocation
    import Testing

    extension Allocations {

        @Test
        func `Memory.Allocation.Histogram.init(values:buckets:)`() {
            let values = [1, 2, 3]
            Self.record("Memory.Allocation.Histogram.init(values:buckets:)", expected: 1) {
                Benchmark.consume(Memory.Allocation.Histogram(values: values, buckets: 1))
            }
        }
    }
#endif
