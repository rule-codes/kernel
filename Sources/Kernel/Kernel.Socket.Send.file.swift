#if os(Linux)
    internal import Linux_Kernel
    public import POSIX_Kernel_File
    public import POSIX_Kernel_Socket

    extension Kernel.Socket.Send {

        public static func file(
            _ file: borrowing Kernel.Descriptor,
            offset: inout Kernel.File.Offset,
            count: Kernel.File.Size,
            to socket: borrowing Kernel.Descriptor
        ) throws(Kernel.Socket.Error) -> Kernel.File.Size {
            try Linux.Kernel.Socket.Send.file(file, offset: &offset, count: count, to: socket)
        }
    }
#elseif os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Darwin_Kernel
    public import POSIX_Kernel_File
    public import POSIX_Kernel_Socket

    extension Kernel.Socket.Send {

        public static func file(
            _ file: borrowing Kernel.Descriptor,
            offset: inout Kernel.File.Offset,
            count: Kernel.File.Size,
            to socket: borrowing Kernel.Descriptor
        ) throws(Kernel.Socket.Error) -> Kernel.File.Size {
            try Apple.Darwin.Kernel.Socket.Send.file(file, offset: &offset, count: count, to: socket)
        }
    }
#endif
