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
