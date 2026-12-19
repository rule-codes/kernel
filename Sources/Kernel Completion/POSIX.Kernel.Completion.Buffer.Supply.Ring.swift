#if !os(Windows)
    import Memory

    extension POSIX.Kernel.Completion.Buffer.Supply {

        // SAFETY: every stored property is immutable; `recycle` serialises its own writes, and `end` is only called by the supply, which is not Sendable.
        @safe
        public final class Ring: @unchecked Sendable {

            package let base: Memory.Address

            package let size: Memory.Address.Count

            package let count: Memory.Pool.Count

            package let exhausted: POSIX.Kernel.Completion.Event.Result

            package let recycle: @Sendable (POSIX.Kernel.Completion.Buffer.Provided.Index) -> Void

            package let end: () -> Void

            package init(
                base: Memory.Address,
                size: Memory.Address.Count,
                count: Memory.Pool.Count,
                exhausted: POSIX.Kernel.Completion.Event.Result,
                recycle: @escaping @Sendable (POSIX.Kernel.Completion.Buffer.Provided.Index) -> Void,
                end: @escaping () -> Void
            ) {
                self.base = base
                self.size = size
                self.count = count
                self.exhausted = exhausted
                self.recycle = recycle
                self.end = end
            }
        }
    }
#endif
