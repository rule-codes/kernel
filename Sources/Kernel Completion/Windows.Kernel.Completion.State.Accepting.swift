#if os(Windows)
    internal import Cardinal
    import Clock
    internal import Memory
    internal import Tagged
    internal import Microsoft_Windows_32_Kernel
    internal import Microsoft_Windows_32_Kernel_Clock
    internal import Microsoft_Windows_32_Kernel_IO
    internal import Microsoft_Windows_32_Kernel_Socket

    extension Windows.Kernel.Completion.State {

        @safe
        final class Accepting {
            var socket: Socket.Descriptor?
            let buffer: UnsafeMutableRawBufferPointer
            let listener: Socket.Overlapped.Handle

            @unsafe
            init(
                socket: consuming Socket.Descriptor,
                buffer: UnsafeMutableRawBufferPointer,
                listener: Socket.Overlapped.Handle
            ) {
                self.socket = consume socket
                unsafe self.buffer = buffer
                self.listener = listener
            }

            deinit {
                unsafe buffer.deallocate()
            }
        }
    }
#endif
