#if Benchmark
    public import Benchmark
    public import Kernel_Memory_Allocation

    extension Benchmark.Probe
    where
        State == Memory.Allocation.Count,
        Observation == Memory.Allocation.Count,
        Failure == Memory.Allocation.Count.Error
    {
        public static var allocations: Self {
            .init(
                start: {
                    Result { () throws(Failure) -> State in try Memory.Allocation.Count.capture() }
                },
                stop: { start in
                    Result { () throws(Failure) -> Observation in try Memory.Allocation.Count.capture().since(start) }
                }
            )
        }
    }
#endif
