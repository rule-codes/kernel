#if !os(Windows)
    internal import Synchronization

    extension POSIX.Kernel.Thread.Handle {

        public final class Reference: Sendable {
            // swift-linter:disable:next lock without reason
            // REASON: `join()` is synchronous and takes the handle once; `deinit` checks that it was taken.
            private let inner: Mutex<POSIX.Kernel.Thread.Handle?>

            public init(_ handle: consuming POSIX.Kernel.Thread.Handle) {
                self.inner = Mutex(Optional(consume handle))
            }

            deinit {
                let joined = inner.withLock { $0 == nil }
                precondition(
                    joined,
                    "Kernel.Thread.Handle.Reference deallocated without join()"
                )
            }
        }
    }

    extension POSIX.Kernel.Thread.Handle.Reference {

        public func join() throws(POSIX.Kernel.Thread.Error) {
            let taken = inner.withLock { $0.take() }
            guard let handle = taken else {
                preconditionFailure(
                    "Kernel.Thread.Handle.Reference.join() called twice"
                )
            }
            try handle.join()
        }
    }
#endif
