#if os(Windows)
    public import Cardinal
    public import Tagged

    extension Windows.Kernel.Completion {

        public struct Submission: Sendable {

            public var token: Token

            public var opcode: Opcode

            public init(opcode: Opcode, token: Token) {
                self.token = token
                self.opcode = opcode
            }
        }
    }

    extension Windows.Kernel.Completion.Submission {

        public typealias Count = Tagged<Windows.Kernel.Completion.Submission, Cardinal>
    }
#endif
