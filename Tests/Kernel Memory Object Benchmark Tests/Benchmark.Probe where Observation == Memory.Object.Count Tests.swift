#if Benchmark && (os(macOS) || os(Linux))
    import Benchmark
    import Cardinal
    import Kernel_Memory_Object
    import Kernel_Memory_Object_Benchmark
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Benchmark.Probe where Observation == Memory.Object.Count Tests` {}

    private final class Instance {}

    @inline(never)
    private func make() -> Instance { Instance() }

    extension `Benchmark.Probe where Observation == Memory.Object.Count Tests` {
        static func counts(
            _ plan: Benchmark.Plan,
            _ operation: @escaping @Sendable (inout Cardinal) -> Void
        ) throws(Benchmark.Execution.Failure<Never, Memory.Object.Count.Error>) -> [Memory.Object.Count] {
            let workload = Benchmark.Workload<Cardinal, Never>(
                setup: { .zero },
                operation: operation,
                teardown: { _ in }
            )
            return try Benchmark.run(plan: plan, workload: workload, probe: .objects).measurement.values
        }
    }

    extension `Benchmark.Probe where Observation == Memory.Object.Count Tests` {
        @Test
        func `each measurement counts the objects its batch makes and lets go`() async {
            await #expect(processExitsWith: .success) {
                let plan = try Benchmark.Plan(warmup: 1, measurements: 3, batch: 4)
                let idle = try `Benchmark.Probe where Observation == Memory.Object.Count Tests`.counts(plan) { count in count = Cardinal(count.rawValue &+ 1) }
                let making = try `Benchmark.Probe where Observation == Memory.Object.Count Tests`.counts(plan) { count in
                    withExtendedLifetime(make()) { count = Cardinal(count.rawValue &+ 1) }
                }
                let made = zip(making, idle).map { $0.since($1) }
                #expect(made.map(\.allocations) == [4, 4, 4])
                #expect(made.map { $0.releases.subtract.saturating($0.retains) } == [4, 4, 4])
            }
        }
    }
#endif
