#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        extension POSIX.Kernel.Event.Driver.Error {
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
