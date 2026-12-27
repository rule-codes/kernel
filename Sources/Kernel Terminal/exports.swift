#if Terminal
    @_exported public import Kernel
    @_exported public import Terminal
    @_exported public import Terminal_Error

    #if os(Windows)
        @_exported public import Microsoft_Windows_32_Kernel_Terminal
    #endif
#endif
