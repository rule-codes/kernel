#if !os(Windows)
    import Memory

    extension POSIX.Kernel.Completion.Buffer.Supply {

        @safe
        public final class Ring: Sendable {

            package let base: Memory.Address

            package let length: UInt32

            package let count: Memory.Pool.Count

            package let exhausted: POSIX.Kernel.Completion.Event.Result

            package let recycle: @Sendable (POSIX.Kernel.Completion.Buffer.Provided.Index) -> Void

            package let end: @Sendable () -> Void

            package init(
                base: Memory.Address,
                length: UInt32,
                count: Memory.Pool.Count,
                exhausted: POSIX.Kernel.Completion.Event.Result,
                recycle: @escaping @Sendable (POSIX.Kernel.Completion.Buffer.Provided.Index) -> Void,
                end: @escaping @Sendable () -> Void
            ) {
                self.base = base
                self.length = length
                self.count = count
                self.exhausted = exhausted
                self.recycle = recycle
                self.end = end
            }
        }
    }
#endif
