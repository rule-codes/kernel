#if Benchmark
    public import Benchmark
    public import Kernel_Memory_Object

    extension Benchmark.Probe
    where
        State == Memory.Object.Count,
        Observation == Memory.Object.Count,
        Failure == Memory.Object.Count.Error
    {
        public static var objects: Self {
            .init(
                start: {
                    Result { () throws(Failure) -> State in try Memory.Object.Count.capture() }
                },
                stop: { start in
                    Result { () throws(Failure) -> Observation in try Memory.Object.Count.capture().since(start) }
                }
            )
        }
    }
#endif
