#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public struct Submission: Sendable {

            public var token: Token

            public var opcode: Opcode

            public var flags: Options

            public var bufferGroup: Buffer.Group

            public var timeout: Swift.Duration?

            public init(
                opcode: Opcode,
                token: Token,
                bufferGroup: Buffer.Group = .none,
                timeout: Swift.Duration? = nil,
                flags: Options = []
            ) {
                self.token = token
                self.opcode = opcode
                self.flags = flags
                self.bufferGroup = bufferGroup
                self.timeout = timeout
            }
        }
    }

    extension POSIX.Kernel.Completion.Submission {

        public typealias Count = Tagged<POSIX.Kernel.Completion.Submission, Cardinal>
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Submission: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Completion.Submission: Swift.Hashable {}
#endif
