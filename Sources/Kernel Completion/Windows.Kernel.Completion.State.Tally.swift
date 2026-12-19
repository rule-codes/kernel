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

        struct Tally {
            var end: Windows.Kernel.Completion.Wait.End = []
            var delivered: UInt = 0
        }
    }
#endif
