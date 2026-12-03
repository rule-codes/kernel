extension Kernel.Thread.Handle {

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: the mutex owns `inner`; `join()` takes it under the lock, and `deinit` runs alone.
    public final class Reference: @unchecked Sendable {
        private var inner: Kernel.Thread.Handle?
        private let mutex: Kernel.Thread.Mutex

        public init(_ handle: consuming Kernel.Thread.Handle) {
            self.inner = consume handle
            self.mutex = Kernel.Thread.Mutex()
        }

        deinit {

            precondition(
                inner == nil,
                "Kernel.Thread.Handle.Reference deallocated without join()"
            )
        }
    }
}

extension Kernel.Thread.Handle.Reference {

    public func join() throws(Kernel.Thread.Error) {
        mutex.lock()
        let taken = inner.take()
        mutex.unlock()
        guard let handle = taken else {
            preconditionFailure(
                "Kernel.Thread.Handle.Reference.join() called twice"
            )
        }
        try handle.join()
    }
}
