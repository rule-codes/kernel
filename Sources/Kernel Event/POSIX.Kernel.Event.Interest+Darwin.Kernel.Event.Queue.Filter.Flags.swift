#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel

        extension Darwin.Kernel.Event.Queue.Filter.Flags {

            /// The vnode notes for an interest, or nil when it names none.
            init?(_ interest: POSIX.Kernel.Event.Interest) {
                var notes: Self = .none
                if interest.contains(.change) { notes = notes | .write | .extend }
                if interest.contains(.attributes) { notes = notes | .attrib | .link }
                if interest.contains(.rename) { notes = notes | .rename }
                if interest.contains(.delete) { notes = notes | .delete }
                if interest.contains(.revoke) { notes = notes | .revoke }
                guard notes != .none else { return nil }
                self = notes
            }
        }

    #endif
#endif
