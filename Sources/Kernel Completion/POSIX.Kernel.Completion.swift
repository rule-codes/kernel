#if !os(Windows)
    public import Clock
    public import Kernel_Event
    public import Tagged

    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        public import POSIX_Kernel_Descriptor
    #endif

    extension POSIX.Kernel {

        public struct Completion: ~Copyable {

            package let driver: Driver

            public let wakeup: POSIX.Kernel.Wakeup.Channel

            public let notification: Notification?

            public let capabilities: Capabilities

            public init(
                driver: consuming Driver,
                wakeup: POSIX.Kernel.Wakeup.Channel,
                notification: consuming Notification?,
                capabilities: Capabilities
            ) {
                self.driver = driver
                self.wakeup = wakeup
                self.notification = notification
                self.capabilities = capabilities
            }
        }
    }

    extension POSIX.Kernel.Completion {

        public func submit(
            _ submission: Submission,
            target: borrowing POSIX.Kernel.Descriptor
        ) throws(Error) {
            try driver._submit(submission, target)
        }

        public func submit(_ submission: Submission) throws(Error) {
            let sentinel = POSIX.Kernel.Descriptor.invalid
            try driver._submit(submission, sentinel)
        }

        @discardableResult
        public func flush() throws(Error) -> Submission.Count {
            try driver._flush()
        }

        @discardableResult
        public func drain(
            _ visitor: (Event) -> Void
        ) -> Event.Count {
            driver._drain(visitor)
        }

        public func wait(
            until deadline: Clock.Continuous.Deadline = .never,
            _ visitor: (Event) -> Void
        ) throws(Error) -> Wait.End {
            try driver._wait(deadline, visitor)
        }

        package var entries: UInt64 { driver._entries() }

        public var overflowCount: Event.Count { driver._overflowCount() }

        public consuming func close() {
            driver._close()
        }
    }

    extension POSIX.Kernel.Completion {

        public static func platform() throws(Error) -> POSIX.Kernel.Completion {
            #if os(Linux)
                try .iouring()
            #else
                throw .unsupportedPlatform
            #endif
        }
    }

    extension POSIX.Kernel.Completion {

        public typealias Token = Tagged<POSIX.Kernel.Completion, UInt64>
    }
#endif
