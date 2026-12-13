#if !os(Windows)
    extension POSIX.Kernel.Event.Driver {

        public struct Timer {

            package let add: (POSIX.Kernel.Event.ID) throws(Error) -> Void

            package let arm: (POSIX.Kernel.Event.ID, Clock.Continuous.Instant) throws(Error) -> Void

            package let disarm: (POSIX.Kernel.Event.ID) throws(Error) -> Void

            package let remove: (POSIX.Kernel.Event.ID) throws(Error) -> Void

            public init(
                add: @escaping (_ id: POSIX.Kernel.Event.ID) throws(Error) -> Void,
                arm: @escaping (_ id: POSIX.Kernel.Event.ID, _ instant: Clock.Continuous.Instant) throws(Error) -> Void,
                disarm: @escaping (_ id: POSIX.Kernel.Event.ID) throws(Error) -> Void,
                remove: @escaping (_ id: POSIX.Kernel.Event.ID) throws(Error) -> Void
            ) {
                self.add = add
                self.arm = arm
                self.disarm = disarm
                self.remove = remove
            }
        }
    }

    extension POSIX.Kernel.Event.Driver.Timer {

        public static var unsupported: Self {
            Self(
                add: { _ throws(POSIX.Kernel.Event.Driver.Error) in throw .unsupportedPlatform },
                arm: { _, _ throws(POSIX.Kernel.Event.Driver.Error) in throw .unsupportedPlatform },
                disarm: { _ throws(POSIX.Kernel.Event.Driver.Error) in throw .unsupportedPlatform },
                remove: { _ throws(POSIX.Kernel.Event.Driver.Error) in throw .unsupportedPlatform }
            )
        }
    }
#endif
