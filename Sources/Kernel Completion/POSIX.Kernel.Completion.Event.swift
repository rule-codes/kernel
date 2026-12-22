#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public struct Event: Sendable {

            public let token: POSIX.Kernel.Completion.Token

            public let result: POSIX.Kernel.Completion.Event.Result

            public let flags: POSIX.Kernel.Completion.Event.Options

            public let buffer: POSIX.Kernel.Completion.Buffer.Provided.Index?

            public init(
                token: POSIX.Kernel.Completion.Token,
                result: POSIX.Kernel.Completion.Event.Result,
                buffer: POSIX.Kernel.Completion.Buffer.Provided.Index? = nil,
                flags: POSIX.Kernel.Completion.Event.Options = []
            ) {
                self.token = token
                self.result = result
                self.flags = flags
                self.buffer = buffer
            }
        }
    }

    extension POSIX.Kernel.Completion.Event {

        public typealias Count = Tagged<POSIX.Kernel.Completion.Event, Cardinal>
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Event: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Completion.Event: Swift.Hashable {}
#endif
