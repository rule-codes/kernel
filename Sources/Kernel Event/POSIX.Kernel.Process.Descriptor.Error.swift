#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    extension POSIX.Kernel.Process.Descriptor {

        // UNFROZEN: a list of failures that gains cases as platforms report more.
        public enum Error: Swift.Error, Sendable, Equatable, Hashable {

            case create(Error::Error.Code)

            case interrupted
        }
    }
#endif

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

#if os(Linux)
    import Linux_Kernel

    extension POSIX.Kernel.Process.Descriptor.Error {
        init(_ processError: Linux.Kernel.Process.Descriptor.Error) {
            switch processError {
            case .create(let code): self = .create(code)
            }
        }
    }
#endif
