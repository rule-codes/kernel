#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public struct Event: Sendable {

            public let token: POSIX.Kernel.Completion.Token

            public let result: POSIX.Kernel.Completion.Event.Result

            public let flags: POSIX.Kernel.Completion.Event.Options

            public init(
                token: POSIX.Kernel.Completion.Token,
                result: POSIX.Kernel.Completion.Event.Result,
                flags: POSIX.Kernel.Completion.Event.Options = []
            ) {
                self.token = token
                self.result = result
                self.flags = flags
            }
        }
    }

    extension POSIX.Kernel.Completion.Event {

        public typealias Count = Tagged<POSIX.Kernel.Completion.Event, Cardinal>
    }
#endif
