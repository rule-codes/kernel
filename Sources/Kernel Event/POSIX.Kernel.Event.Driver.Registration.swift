#if !os(Windows)
    extension POSIX.Kernel.Event.Driver {

        package struct Registration: ~Copyable, Sendable {
            package let descriptor: POSIX.Kernel.Descriptor
            package var interest: POSIX.Kernel.Event.Interest

            var armedInterest: POSIX.Kernel.Event.Interest = []

            package init(descriptor: consuming POSIX.Kernel.Descriptor, interest: POSIX.Kernel.Event.Interest) {
                self.descriptor = descriptor
                self.interest = interest
            }
        }
    }
#endif
