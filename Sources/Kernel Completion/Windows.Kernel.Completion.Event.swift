#if os(Windows)
    public import Cardinal
    public import Tagged

    extension Windows.Kernel.Completion {

        public struct Event: Sendable {

            public let token: Windows.Kernel.Completion.Token

            public let result: Windows.Kernel.Completion.Event.Result

            public init(
                token: Windows.Kernel.Completion.Token,
                result: Windows.Kernel.Completion.Event.Result
            ) {
                self.token = token
                self.result = result
            }
        }
    }

    extension Windows.Kernel.Completion.Event {

        public typealias Count = Tagged<Windows.Kernel.Completion.Event, Cardinal>
    }
#endif
