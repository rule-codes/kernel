#if os(Linux)
    @_spi(Syscall) package import Linux_Kernel

    extension POSIX.Kernel.Wakeup {

        package final class Source: Sendable {

            package let descriptor: Linux.Kernel.Event.Descriptor

            package init(descriptor: consuming Linux.Kernel.Event.Descriptor) {
                self.descriptor = descriptor
            }
        }
    }

    extension POSIX.Kernel.Wakeup.Source {

        package var channel: POSIX.Kernel.Wakeup.Channel {
            POSIX.Kernel.Wakeup.Channel(signal: { self.descriptor.signal() })
        }
    }
#endif
