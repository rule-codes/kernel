#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        extension Linux.Kernel.Event.Poll.Data {

            init(registrationID id: POSIX.Kernel.Event.ID) {
                self = id.map { UInt64($0) }.retag(Linux.Kernel.Event.Poll.self)
            }
        }

    #endif
#endif
