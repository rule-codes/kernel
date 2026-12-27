#if os(Linux)

    import Kernel
    import Synchronization

    extension POSIX.Kernel.Descriptor.Test {

        final class Flag: Sendable {
            private let state = Atomic<Bool>(true)
        }
    }

    extension POSIX.Kernel.Descriptor.Test.Flag {

        var isSet: Bool { state.load(ordering: .acquiring) }

        func clear() { state.store(false, ordering: .releasing) }
    }
#endif
