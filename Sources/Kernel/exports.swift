@_exported public import Clock
@_exported public import Kernel_Completion
@_exported public import Kernel_Core
@_exported public import Kernel_Event
@_exported public import Kernel_File
@_exported public import Kernel_System
@_exported public import Kernel_Thread

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Android) || os(OpenBSD)
    @_exported public import ISO_9945_Kernel_Clock
#elseif os(Windows)
    @_exported public import Microsoft_Windows_32_Kernel_Clock
    @_exported public import String
    @_exported public import Windows
#endif

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    @_exported public import POSIX_Kernel_Socket

#endif

#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    @_exported public import POSIX_Kernel_Lock
#elseif os(Windows)
    @_exported public import Windows_Kernel_Lock
#endif

#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    public typealias Kernel = POSIX.Kernel
#elseif os(Windows)
    public typealias Kernel = Windows.Kernel
#endif

#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    @_exported public import POSIX_Kernel_Descriptor
    @_exported public import POSIX_Kernel_Directory
    @_exported public import POSIX_Kernel_Socket
#elseif os(Windows)
    @_exported public import Windows_Kernel_Descriptor
    @_exported public import Windows_Kernel_Directory
    @_exported public import Windows_Kernel_Socket
#endif
