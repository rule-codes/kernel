#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        extension Linux.Kernel.Event.Interest {

            init(_ interest: POSIX.Kernel.Event.Interest) {
                var projected: Self = []
                if interest.contains(.read) { projected.insert(.read) }
                if interest.contains(.write) { projected.insert(.write) }
                if interest.contains(.priority) { projected.insert(.priority) }
                self = projected
            }
        }

    #endif
#endif
