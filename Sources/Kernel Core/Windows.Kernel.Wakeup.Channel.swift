#if os(Windows)
    public import Windows

    extension Windows.Kernel.Wakeup {

        public struct Channel: Sendable {
            private let signal: @Sendable () -> Void

            public init(signal: @escaping @Sendable () -> Void) {
                self.signal = signal
            }
        }
    }

    extension Windows.Kernel.Wakeup.Channel {

        public func wake() {
            signal()
        }
    }
#endif
