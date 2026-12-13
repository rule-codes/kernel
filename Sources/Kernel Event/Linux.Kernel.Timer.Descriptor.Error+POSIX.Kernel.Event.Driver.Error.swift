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
