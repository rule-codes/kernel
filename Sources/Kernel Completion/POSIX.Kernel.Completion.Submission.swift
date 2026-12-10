#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public struct Submission: Sendable {

            public var token: Token

            public var opcode: Opcode

            public var flags: Options

            public var bufferGroup: Buffer.Group

            public init(
                opcode: Opcode,
                token: Token,
                bufferGroup: Buffer.Group = .none,
                flags: Options = []
            ) {
                self.token = token
                self.opcode = opcode
                self.flags = flags
                self.bufferGroup = bufferGroup
            }
        }
    }

    extension POSIX.Kernel.Completion.Submission {

        @available(*, deprecated, message: "rewrite: Kernel.Completion.Submission(opcode: $0, token: $1, bufferGroup: $3, flags: $2)")
        public init(
            opcode: Opcode,
            token: POSIX.Kernel.Completion.Token,
            flags: Options,
            bufferGroup: POSIX.Kernel.Completion.Buffer.Group
        ) {
            self.init(opcode: opcode, token: token, bufferGroup: bufferGroup, flags: flags)
        }
    }

    extension POSIX.Kernel.Completion.Submission {

        public typealias Count = Tagged<POSIX.Kernel.Completion.Submission, Cardinal>
    }
#endif
