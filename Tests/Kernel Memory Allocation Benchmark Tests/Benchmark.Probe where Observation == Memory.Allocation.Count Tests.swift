#if Benchmark && (os(macOS) || os(Linux))
    import Benchmark
    import Cardinal
    import Kernel_Memory_Allocation
    import Kernel_Memory_Allocation_Benchmark
    import Standard_Library_Extensions_Test_Support
    import Testing

    import ISO_9945_C_Library

    enum `Benchmark.Probe+Allocations Tests` {}

    extension `Benchmark.Probe+Allocations Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Benchmark.Probe+Allocations Tests` {
        static func calls(
            _ plan: Benchmark.Plan,
            _ operation: @escaping @Sendable (inout Cardinal) -> Void
        ) throws(Benchmark.Execution.Failure<Never, Memory.Allocation.Count.Error>) -> [UInt] {
            let workload = Benchmark.Workload<Cardinal, Never>(
                setup: { .zero },
                operation: operation,
                teardown: { _ in }
            )
            let receipt = try Benchmark.run(plan: plan, workload: workload, probe: .allocations)
            return receipt.measurement.values.map(\.calls.rawValue)
        }
    }

    extension `Benchmark.Probe+Allocations Tests`.Test.Unit {
        @Test(.hang)
        func `each measurement counts the allocation calls of its batch`() async {
            await #expect(processExitsWith: .success) {
                let plan = try Benchmark.Plan(warmup: 1, measurements: 3, batch: 4)
                let idle = try `Benchmark.Probe+Allocations Tests`.calls(plan) { count in count = Cardinal(count.rawValue &+ 1) }
                let allocating = try `Benchmark.Probe+Allocations Tests`.calls(plan) { count in
                    let pointer = unsafe malloc(16)
                    count = Cardinal(count.rawValue &+ UInt(bitPattern: pointer))
                    unsafe free(pointer)
                }
                #expect(allocating == idle.map { $0 + 4 })
                #expect(Set(idle).count == 1)
            }
        }
    }
#endif
