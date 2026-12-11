#if Glob
    @_exported public import Kernel_Core
    #if os(Windows)
        @_exported public import Windows_Kernel_Glob
    #else
        @_exported public import POSIX_Kernel_Glob
    #endif
#endif
