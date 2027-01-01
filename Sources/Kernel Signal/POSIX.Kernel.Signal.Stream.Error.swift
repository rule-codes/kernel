#if !os(Windows)
    public import POSIX_Kernel_Signal
    public import POSIX_Kernel_File
    public import POSIX_Kernel_Thread

    extension POSIX.Kernel.Signal.Stream {

        public enum Error: Swift.Error, Equatable {
            case uncatchable(POSIX.Kernel.Signal.Number)
            case pipe(POSIX.Kernel.Pipe.Error)
            case thread(POSIX.Kernel.Thread.Error)
            case action(POSIX.Kernel.Signal.Error)
        }
    }

    extension POSIX.Kernel.Signal.Stream.Error: Swift.Hashable {}
#endif
