#if !os(Windows)
    internal import Synchronization

    extension POSIX.Kernel.Thread.Handle {

        public final class Reference: Sendable {
            // SAFETY: `join()` and `deinit` are synchronous, and whichever comes first takes the handle out.
            private let inner: Mutex<POSIX.Kernel.Thread.Handle?>

            public init(_ handle: consuming POSIX.Kernel.Thread.Handle) {
                self.inner = Mutex(Optional(consume handle))
            }

            deinit {
                guard let handle = inner.withLock({ $0.take() }) else { return }
                do throws(POSIX.Kernel.Thread.Error) {
                    try handle.detach()
                } catch {}
            }
        }
    }

    extension POSIX.Kernel.Thread.Handle.Reference {

        public func join() throws(POSIX.Kernel.Thread.Error) {
            guard let handle = inner.withLock({ $0.take() }) else { throw .join(.ESRCH) }
            try handle.join()
        }
    }
#endif
