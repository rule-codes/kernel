#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    import Darwin_Kernel

    extension POSIX.Kernel.Process.Descriptor.Error {
        init(_ kqueueError: Darwin.Kernel.Event.Queue.Error) {
            switch kqueueError {
            case .create(let code), .kevent(let code): self = .create(code)
            case .interrupted: self = .interrupted
            }
        }
    }
#endif
