#if !os(Windows)
    public import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal {

        public enum Termination {}
    }

    extension POSIX.Kernel.Signal.Termination {

        public static let signals: [POSIX.Kernel.Signal.Number] = [.terminate, .interrupt]

        public static func wait() async throws(Error) -> POSIX.Kernel.Signal.Number? {
            var iterator = try POSIX.Kernel.Signal.Stream(signals).makeAsyncIterator()
            return await iterator.next()
        }
    }
#endif
