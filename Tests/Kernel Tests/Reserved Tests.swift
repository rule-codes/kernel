#if os(Linux)

    import Error
    import Kernel_Event
    import Kernel_Test_Support
    import Linux_Kernel
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable @_spi(Syscall) import Kernel
    @testable @_spi(Syscall) import Kernel_Completion

    @Suite struct `Reserved Tests` {
        @Test func `a failed wakeup eventfd reaches the completion error`() {
            typealias Failure = POSIX.Kernel.Completion.Error
            #expect(Failure(Linux.Kernel.Event.Descriptor.Error.create(.EMFILE)) == .platform(.EMFILE))
            #expect(Failure(Linux.Kernel.Event.Descriptor.Error.wouldBlock) == .platform(.EINVAL))
        }

        @Test(.enabled(if: Linux.Kernel.IO.Uring.isSupported), .hang)
        func `waiting for readiness completes when the pipe is written`() throws {
            let completion = try POSIX.Kernel.Completion.platform()
            let pipe = try Kernel.Event.Test.pipe()
            Kernel.Event.Test.write(pipe.write)

            try completion.submit(.init(opcode: .readiness(events: .read), token: .init(1)), target: pipe.read)
            var succeeded: Bool?
            while succeeded == nil {
                _ = try completion.wait { event in succeeded = event.result.isSuccess }
            }
            #expect(succeeded == true)
            completion.close()
        }
    }

#endif
