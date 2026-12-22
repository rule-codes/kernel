#if !os(Windows)
    import Cardinal

    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
        import Darwin_Kernel
    #elseif os(Linux)
        import Linux_Kernel
    #endif

    extension POSIX.Kernel.Event.Driver {

        public enum Error: Swift.Error, Sendable, Equatable {

            case platform(Error::Error.Code)

            case invalidDescriptor

            case notRegistered

            case unsupportedPlatform
        }
    }

    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ kqueueError: Darwin.Kernel.Event.Queue.Error) {
                switch kqueueError {
                case .create(let code): self = .platform(code)
                case .kevent(let code): self = .platform(code)
                case .interrupted: self = .platform(.EINTR)
                }
            }
        }

    #elseif os(Linux)

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ timerError: Linux.Kernel.Timer.Descriptor.Error) {
                self = .platform(timerError.code)
            }

            init(_ eventfdError: Linux.Kernel.Event.Descriptor.Error) {
                switch eventfdError {
                case .create(let code): self = .platform(code)
                case .read(let code): self = .platform(code)
                case .write(let code): self = .platform(code)
                case .wouldBlock: self = .platform(.EAGAIN)
                }
            }

            init(_ epollError: Linux.Kernel.Event.Poll.Error) {
                switch epollError {
                case .create(let code): self = .platform(code)
                case .ctl(let code): self = .platform(code)
                case .wait(let code): self = .platform(code)
                case .interrupted: self = .platform(.EINTR)
                }
            }
        }

    #endif
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Event.Driver.Error: Swift.Hashable {}
#endif
