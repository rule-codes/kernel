#if !os(Windows)

    public import Kernel

    extension POSIX.Kernel.Event {

        public enum Test {

            public struct Error: Swift.Error, Sendable {
                public init() {}
            }

            public static func pipe() throws(Error) -> POSIX.Kernel.Pipe.Descriptors {
                do throws(POSIX.Kernel.Pipe.Error) {
                    return try POSIX.Kernel.Pipe.pipe()
                } catch {
                    throw Error()
                }
            }

            public static func close(_ fd: consuming POSIX.Kernel.Descriptor) {
                do throws(POSIX.Kernel.Close.Error) {
                    try POSIX.Kernel.Close.close(fd)
                } catch {
                }
            }

            public static func write(_ fd: borrowing POSIX.Kernel.Descriptor, value: UInt8 = 1) {
                var byte = value
                withUnsafeBytes(of: &byte) { buffer in
                    do throws(POSIX.Kernel.IO.Write.Error) {
                        _ = try unsafe POSIX.Kernel.IO.Write.write(fd, from: buffer)
                    } catch {
                    }
                }
            }

            public static func drain(_ fd: borrowing POSIX.Kernel.Descriptor) {
                var byte: UInt8 = 0
                withUnsafeMutableBytes(of: &byte) { buffer in
                    do throws(POSIX.Kernel.IO.Read.Error) {
                        _ = try unsafe POSIX.Kernel.IO.Read.read(fd, into: buffer)
                    } catch {
                    }
                }
            }
        }
    }

    extension POSIX.Kernel.Event.Test {
    }

#endif
