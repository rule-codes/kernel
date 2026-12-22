#if !os(Windows)
    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        public import POSIX_Kernel_Descriptor
    #endif

    public import Clock
    public import Memory

    extension POSIX.Kernel.Completion {

        public struct Driver: ~Copyable {

            package let _submit:
                (
                    POSIX.Kernel.Completion.Submission,
                    borrowing POSIX.Kernel.Descriptor
                ) throws(POSIX.Kernel.Completion.Error) -> Void

            package let _flush: () throws(POSIX.Kernel.Completion.Error) -> Submission.Count

            package let _drain:
                (
                    (POSIX.Kernel.Completion.Event) -> Void
                ) -> Event.Count

            package let _wait:
                (
                    Clock.Continuous.Deadline,
                    (POSIX.Kernel.Completion.Event) -> Void
                ) throws(POSIX.Kernel.Completion.Error) -> Wait.End

            package let _register:
                (
                    Memory.Address,
                    Memory.Address.Count,
                    Memory.Pool.Count
                ) throws(POSIX.Kernel.Completion.Error) -> Void

            package let _unregister: @Sendable (consuming Memory.Allocator<Memory.Heap>.Pool) -> Void

            package let _provide:
                (
                    Buffer.Group,
                    Memory.Pool.Count,
                    Memory.Address.Count
                ) throws(POSIX.Kernel.Completion.Error) -> Buffer.Supply.Ring

            package let _entries: () -> UInt64

            package let _close: () -> Void

            package let _overflowCount: () -> Event.Count

            public init(
                submit:
                    @escaping (POSIX.Kernel.Completion.Submission, borrowing POSIX.Kernel.Descriptor) throws(POSIX.Kernel.Completion.Error) -> Void,
                flush: @escaping () throws(POSIX.Kernel.Completion.Error) -> Submission.Count,
                drain: @escaping ((POSIX.Kernel.Completion.Event) -> Void) -> Event.Count,
                wait:
                    @escaping (Clock.Continuous.Deadline, (POSIX.Kernel.Completion.Event) -> Void) throws(POSIX.Kernel.Completion.Error) -> Wait.End,
                register:
                    @escaping (Memory.Address, Memory.Address.Count, Memory.Pool.Count) throws(POSIX.Kernel.Completion.Error) -> Void = { _, _, _ throws(POSIX.Kernel.Completion.Error) in
                        throw .unsupportedPlatform
                    },
                unregister: @escaping @Sendable (consuming Memory.Allocator<Memory.Heap>.Pool) -> Void = { _ in },
                provide:
                    @escaping (Buffer.Group, Memory.Pool.Count, Memory.Address.Count) throws(POSIX.Kernel.Completion.Error) -> Buffer.Supply.Ring = { _, _, _ throws(POSIX.Kernel.Completion.Error) in
                        throw .unsupportedPlatform
                    },
                entries: @escaping () -> UInt64 = { 0 },
                close: @escaping () -> Void,
                overflowCount: @escaping () -> Event.Count = { .zero }
            ) {
                self._submit = submit
                self._flush = flush
                self._drain = drain
                self._wait = wait
                self._register = register
                self._unregister = unregister
                self._provide = provide
                self._entries = entries
                self._close = close
                self._overflowCount = overflowCount
            }
        }
    }
#endif
