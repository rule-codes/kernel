#if !os(Windows)
    internal import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Stream {

        internal final class Subscription: Sendable {

            internal let identifier: UInt64

            internal init(identifier: UInt64) {
                self.identifier = identifier
            }

            deinit {
                Owner.end(identifier)
            }
        }
    }
#endif
