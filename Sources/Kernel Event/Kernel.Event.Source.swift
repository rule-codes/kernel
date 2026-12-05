#if !os(Windows)
    extension POSIX.Kernel.Event {

        public struct Source: ~Copyable {
            package let driver: POSIX.Kernel.Event.Driver

            public let wakeup: POSIX.Kernel.Wakeup.Channel

            public init(driver: consuming POSIX.Kernel.Event.Driver, wakeup: POSIX.Kernel.Wakeup.Channel) {
                self.driver = driver
                self.wakeup = wakeup
            }
        }
    }

    extension POSIX.Kernel.Event.Source {
        public func register(
            descriptor: consuming POSIX.Kernel.Descriptor,
            interest: POSIX.Kernel.Event.Interest
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.ID {
            try driver._register(descriptor, interest)
        }

        public func modify(
            id: POSIX.Kernel.Event.ID,
            interest: POSIX.Kernel.Event.Interest
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._modify(id, interest)
        }

        public func deregister(
            id: POSIX.Kernel.Event.ID
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._deregister(id)
        }

        public func arm(
            id: POSIX.Kernel.Event.ID,
            interest: POSIX.Kernel.Event.Interest
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._arm(id, interest)
        }

        public func poll(
            deadline: Clock.Continuous.Deadline?,
            into buffer: inout [POSIX.Kernel.Event]
        ) throws(POSIX.Kernel.Event.Driver.Error) -> Int {
            try driver._poll(deadline, &buffer)
        }

        public consuming func close() {
            driver._close()
        }
    }
#endif

#if !os(Windows)
    extension POSIX.Kernel.Event.Source {

        public static func platform() throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
            #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
                try .kqueue()
            #elseif os(Linux)
                try .epoll()
            #else

                throw .unsupportedPlatform
            #endif
        }
    }
#endif
