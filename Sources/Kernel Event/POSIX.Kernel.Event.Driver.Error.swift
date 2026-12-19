#if !os(Windows)
    extension POSIX.Kernel.Event.Driver {

        public enum Error: Swift.Error, Sendable, Equatable {

            case platform(Error::Error.Code)

            case invalidDescriptor

            case notRegistered

            case unsupportedPlatform
        }
    }
#endif

#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ kqueueError: Darwin.Kernel.Event.Queue.Error) {
                switch kqueueError {
                case .create(let code): self = .platform(code)
                case .kevent(let code): self = .platform(code)
                case .interrupted: self = .platform(.EINTR)
                }
            }
        }

    #endif
#endif

#if !os(Windows)
    #if os(Linux)

        import Linux_Kernel

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ timerError: Linux.Kernel.Timer.Descriptor.Error) {
                self = .platform(timerError.code)
            }
        }

    #endif
#endif
