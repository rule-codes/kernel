@_exported public import ASCII
@_exported public import Binary
@_exported public import CPU
@_exported public import Cardinal
@_exported public import Clock
@_exported public import Error
@_exported public import Memory
@_exported public import Ownership
@_exported public import Path
@_exported public import Queue
@_exported public import Random
@_exported public import Sendability
@_exported public import Space
@_exported public import Tagged
@_exported public import Time

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Android) || os(OpenBSD)
    @_exported public import POSIX
    @_exported public import POSIX_Kernel_Descriptor
    @_exported public import POSIX_Kernel_Directory
    @_exported public import POSIX_Kernel_Environment
    @_exported public import POSIX_Kernel_File
    @_exported public import POSIX_Kernel_Identity
    @_exported public import POSIX_Kernel_Lock
    @_exported public import POSIX_Kernel_Memory
    @_exported public import POSIX_Kernel_Poll
    @_exported public import POSIX_Kernel_Process
    @_exported public import POSIX_Kernel_Signal
    @_exported public import POSIX_Kernel_Socket
    @_exported public import POSIX_Kernel_System
    @_exported public import POSIX_Kernel_Terminal
    @_exported public import POSIX_Kernel_Thread
#endif

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    @_exported public import Darwin_Kernel
#elseif os(Linux) || os(Android) || os(OpenBSD)
    @_exported public import Linux_Kernel
#elseif os(Windows)
    @_exported public import Windows
    @_exported public import Windows_Kernel_Descriptor
    @_exported public import Windows_Kernel_Directory
    @_exported public import Windows_Kernel_Environment
    @_exported public import Windows_Kernel_File
    @_exported public import Windows_Kernel_Identity
    @_exported public import Windows_Kernel_Lock
    @_exported public import Windows_Kernel_Process
    @_exported public import Windows_Kernel_Socket
    @_exported public import Windows_Kernel_Thread
#endif

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Android) || os(OpenBSD)
    @_exported public import ISO_9945_Kernel_Clock
    @_exported public import ISO_9945_Kernel_File
    @_exported public import ISO_9945_Kernel_Time
#elseif os(Windows)
    @_exported public import Microsoft_Windows_32_Kernel_Clock
    @_exported public import Microsoft_Windows_32_Kernel_File
    @_exported public import Microsoft_Windows_32_Kernel_Memory_Map
    @_exported public import Microsoft_Windows_32_Kernel_System
    @_exported public import Microsoft_Windows_32_Kernel_Time
#endif
