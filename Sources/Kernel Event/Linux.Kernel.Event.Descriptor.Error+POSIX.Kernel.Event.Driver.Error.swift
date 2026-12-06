#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ eventfdError: Linux.Kernel.Event.Descriptor.Error) {
                switch eventfdError {
                case .create(let code): self = .platform(code)
                case .read(let code): self = .platform(code)
                case .write(let code): self = .platform(code)
                case .wouldBlock: self = .platform(.EAGAIN)
                }
            }
        }

    #endif
#endif
