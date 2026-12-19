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

        enum Step {
            case transfer
            case accept(Accepting)
            case connect(Socket.Overlapped.Handle)
        }
    }
#endif
