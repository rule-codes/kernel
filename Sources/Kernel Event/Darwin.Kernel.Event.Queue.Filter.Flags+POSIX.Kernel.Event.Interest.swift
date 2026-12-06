#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel

        extension POSIX.Kernel.Event.Interest {

            /// The vnode interests a fired event's notes report.
            init(_ notes: Darwin.Kernel.Event.Queue.Filter.Flags) {
                self = []
                if notes.contains(.write) || notes.contains(.extend) { insert(.change) }
                if notes.contains(.attrib) || notes.contains(.link) { insert(.attributes) }
                if notes.contains(.rename) { insert(.rename) }
                if notes.contains(.delete) { insert(.delete) }
                if notes.contains(.revoke) { insert(.revoke) }
            }
        }

    #endif
#endif
