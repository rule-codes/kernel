#if !os(Windows)

    import Error
    import POSIX_Kernel_File
    import POSIX_Kernel_Signal
    import POSIX_Kernel_Thread
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Kernel_Signal

    @Suite struct `POSIX.Kernel.Signal.Stream.Owner Tests` {

        typealias Owner = POSIX.Kernel.Signal.Stream.Owner
        typealias Channel = Result<POSIX.Kernel.Pipe.Descriptors, POSIX.Kernel.Pipe.Error>

        @Test(.hang)
        func `a signal is sent as one byte and the reader ends with the channel`() throws {
            let pipe = try POSIX.Kernel.Pipe.pipe()
            Owner.send(15, to: pipe.write)
            var bytes: [UInt8] = [0, 0]
            let count = try bytes.withUnsafeMutableBytes { try unsafe POSIX.Kernel.IO.Read.read(pipe.read, into: $0) }
            #expect(count == .one)
            #expect(bytes == [15, 0])
            Owner.send(15, to: pipe.read)
            Owner.read(pipe.write)
        }

        @Test
        func `watching starts once, and again after it failed`() throws {
            var state = Owner.State()
            #expect(throws: POSIX.Kernel.Signal.Stream.Error.thread(.create(.EAGAIN))) {
                try Owner.start(&state) { () throws(POSIX.Kernel.Thread.Error) in throw .create(.EAGAIN) }
            }
            var started = 0
            for _ in 0..<2 { try Owner.start(&state) { started += 1 } }
            #expect(started == 1)
        }

        @Test
        func `a channel that did not open is not used`() throws {
            var used = 0
            Owner.open(Channel.success(try POSIX.Kernel.Pipe.pipe())) { _ in used += 1 }
            #expect(used == 1)
            Owner.open(Channel.failure(.platform(Error::Error(code: .EMFILE)))) { _ in used += 1 }
            #expect(used == 1)
        }
    }

#endif
