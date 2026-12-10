#if !os(Windows)
    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        public import POSIX_Kernel_Descriptor
    #endif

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

            package let _close: () -> Void

            package let _overflowCount: () -> Event.Count

            public init(
                submit:
                    @escaping (POSIX.Kernel.Completion.Submission, borrowing POSIX.Kernel.Descriptor) throws(POSIX.Kernel.Completion.Error) -> Void,
                flush: @escaping () throws(POSIX.Kernel.Completion.Error) -> Submission.Count,
                drain: @escaping ((POSIX.Kernel.Completion.Event) -> Void) -> Event.Count,
                close: @escaping () -> Void,
                overflowCount: @escaping () -> Event.Count = { .zero }
            ) {
                self._submit = submit
                self._flush = flush
                self._drain = drain
                self._close = close
                self._overflowCount = overflowCount
            }
        }
    }
#endif
