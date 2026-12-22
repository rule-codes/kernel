#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Dependency
    import Testing

    extension Allocations {

        @Test
        func `__DependencyGenerator.Date.constant(_:)`() {
            Self.record("__DependencyGenerator.Date.constant(_:)", expected: 1) {
                Benchmark.consume(__DependencyGenerator.Date.constant(Time.Instant(secondsSinceUnixEpoch: 1)))
            }
        }

        @Test
        func `__DependencyGenerator.Date.testValue`() {
            Self.record("__DependencyGenerator.Date.testValue", expected: 1) {
                Benchmark.consume(__DependencyGenerator.Date.testValue)
            }
        }
    }
#endif
