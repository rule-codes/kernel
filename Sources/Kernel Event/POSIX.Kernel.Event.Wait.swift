#if !os(Windows)
    extension POSIX.Kernel.Event {

        public struct Wait: ~Copyable {

            package let state: State

            public let wakeup: POSIX.Kernel.Wakeup.Channel

            package init(state: State, wakeup: POSIX.Kernel.Wakeup.Channel) {
                self.state = state
                self.wakeup = wakeup
            }
        }
    }

    extension POSIX.Kernel.Event.Wait {

        public init() throws(POSIX.Kernel.Event.Driver.Error) {
            let (state, wakeup) = try State.make()
            self.init(state: state, wakeup: wakeup)
        }

        public func wait(
            for interest: POSIX.Kernel.Event.Interest,
            on descriptor: borrowing POSIX.Kernel.Descriptor,
            until deadline: Clock.Continuous.Deadline?
        ) throws(POSIX.Kernel.Event.Driver.Error) -> Outcome {
            try state.wait(for: interest, on: descriptor, until: deadline)
        }
    }
#endif
