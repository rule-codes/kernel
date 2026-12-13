#if os(Windows)
    public import Clock
    public import Windows_Kernel_Descriptor
    public import Windows_Kernel_Socket

    extension Windows.Kernel {

        public struct Completion: ~Copyable {

            package let state: State

            public let wakeup: Windows.Kernel.Wakeup.Channel

            package init(state: State, wakeup: Windows.Kernel.Wakeup.Channel) {
                self.state = state
                self.wakeup = wakeup
            }
        }
    }

    extension Windows.Kernel.Completion {

        public func attach(_ file: borrowing Windows.Kernel.Descriptor) throws(Error) {
            try state.attach(file)
        }

        public func attach(_ socket: borrowing Windows.Kernel.Socket.Descriptor) throws(Error) {
            try state.attach(socket)
        }

        public func submit(_ submission: Submission) throws(Error) {
            try state.submit(submission)
        }

        public func submit(
            _ submission: Submission,
            target: borrowing Windows.Kernel.Descriptor
        ) throws(Error) {
            try state.submit(submission, file: target)
        }

        public func submit(
            _ submission: Submission,
            target: borrowing Windows.Kernel.Socket.Descriptor
        ) throws(Error) {
            try state.submit(submission, socket: target)
        }

        @discardableResult
        public func flush() throws(Error) -> Submission.Count {
            state.flush()
        }

        @discardableResult
        public func drain(
            _ visitor: (Event) -> Void
        ) -> Event.Count {
            state.drain(visitor)
        }

        public func wait(
            until deadline: Clock.Continuous.Deadline = .never,
            _ visitor: (Event) -> Void
        ) throws(Error) -> Wait.End {
            try state.wait(until: deadline, visitor)
        }

        // swift-linter:disable:next fleet word
        // REASON: names the socket that AcceptEx took a connection on; it is no verdict.
        public func accepted(_ token: Token) -> Windows.Kernel.Socket.Descriptor? {
            state.accepted(token)
        }

        package var entries: UInt64 { state.entries }

        public consuming func close() {
            state.teardown()
        }
    }

    extension Windows.Kernel.Completion {

        public static func platform() throws(Error) -> Windows.Kernel.Completion {
            try .port()
        }

        public static func port(capacity: Int = 256) throws(Error) -> Windows.Kernel.Completion {
            precondition(capacity > 0, "A completion has room for at least one operation")
            let state = try State(capacity: capacity)
            return Windows.Kernel.Completion(
                state: state,
                wakeup: Windows.Kernel.Wakeup.Channel(signal: state.signal())
            )
        }
    }
#endif
