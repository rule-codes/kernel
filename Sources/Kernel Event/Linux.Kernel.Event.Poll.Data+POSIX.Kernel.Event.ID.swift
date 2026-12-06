#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        extension POSIX.Kernel.Event.ID {

            init?(pollData: Linux.Kernel.Event.Poll.Data) {
                guard pollData != .zero else { return nil }
                self = pollData.map { UInt(truncatingIfNeeded: $0) }.retag(POSIX.Kernel.Event.self)
            }
        }

    #endif
#endif
