#if os(Linux)

    import Error
    import Linux_Kernel
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable @_spi(Syscall) import Kernel_Event

    @Suite struct `POSIX.Kernel.Event.Driver.Error Tests` {
        private typealias Failure = POSIX.Kernel.Event.Driver.Error

        @Test(.hang) func `a failed timer or eventfd call reports its code`() {
            #expect(Failure(Linux.Kernel.Timer.Descriptor.Error.create(.EMFILE)) == .platform(.EMFILE))
            #expect(Failure(Linux.Kernel.Event.Descriptor.Error.create(.EMFILE)) == .platform(.EMFILE))
            #expect(Failure(Linux.Kernel.Event.Descriptor.Error.read(.EIO)) == .platform(.EIO))
            #expect(Failure(Linux.Kernel.Event.Descriptor.Error.write(.EIO)) == .platform(.EIO))
            #expect(Failure(Linux.Kernel.Event.Descriptor.Error.wouldBlock) == .platform(.EAGAIN))
        }

        @Test(.hang) func `a failed epoll call reports its code`() {
            #expect(Failure(Linux.Kernel.Event.Poll.Error.create(.EMFILE)) == .platform(.EMFILE))
            #expect(Failure(Linux.Kernel.Event.Poll.Error.ctl(.EPERM)) == .platform(.EPERM))
            #expect(Failure(Linux.Kernel.Event.Poll.Error.wait(.EINVAL)) == .platform(.EINVAL))
            #expect(Failure(Linux.Kernel.Event.Poll.Error.interrupted) == .platform(.EINTR))
        }
    }

#endif
