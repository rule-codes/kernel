#if !os(Windows)
    extension POSIX.Kernel.Event.Driver {

        package struct Registration: ~Copyable, Sendable {
            package let descriptor: POSIX.Kernel.Descriptor
            package var interest: POSIX.Kernel.Event.Interest
            package let trigger: POSIX.Kernel.Event.Trigger

            var armedInterest: POSIX.Kernel.Event.Interest = []

            package init(
                descriptor: consuming POSIX.Kernel.Descriptor,
                interest: POSIX.Kernel.Event.Interest,
                trigger: POSIX.Kernel.Event.Trigger
            ) {
                self.descriptor = descriptor
                self.interest = interest
                self.trigger = trigger
            }
        }
    }
#endif
