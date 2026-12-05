#if !os(Windows)

    public import Kernel

    extension Kernel.Event {

        public enum Test {

            public struct Error: Swift.Error, Sendable {
                public init() {}
            }

            public static func pipe() throws(Error) -> Kernel.Pipe.Descriptors {
                do throws(Kernel.Pipe.Error) {
                    return try Kernel.Pipe.pipe()
                } catch {
                    throw Error()
                }
            }

            public static func close(_ fd: consuming Kernel.Descriptor) {
                do throws(Kernel.Close.Error) {
                    try Kernel.Close.close(fd)
                } catch {
                    // A test that closes without checking has nothing to report.
                }
            }

            public static func write(_ fd: borrowing Kernel.Descriptor, value: UInt8 = 1) {
                var byte = value
                withUnsafeBytes(of: &byte) { buffer in
                    do throws(POSIX.Kernel.IO.Write.Error) {
                        _ = try unsafe POSIX.Kernel.IO.Write.write(fd, from: buffer)
                    } catch {
                        // The byte only wakes the reader; a full pipe is already awake.
                    }
                }
            }

            public static func drain(_ fd: borrowing Kernel.Descriptor) {
                var byte: UInt8 = 0
                withUnsafeMutableBytes(of: &byte) { buffer in
                    do throws(POSIX.Kernel.IO.Read.Error) {
                        _ = try unsafe POSIX.Kernel.IO.Read.read(fd, into: buffer)
                    } catch {
                        // An empty pipe has nothing to drain.
                    }
                }
            }
        }
    }

    extension Kernel.Event.Test {

        @available(*, deprecated, renamed: "Error")
        public typealias PipeError = Kernel.Event.Test.Error

        @available(*, deprecated, renamed: "pipe()")
        public static func makePipe() throws(Error) -> Kernel.Pipe.Descriptors {
            try pipe()
        }

        @available(*, deprecated, renamed: "close(_:)")
        public static func closeNoThrow(_ fd: consuming Kernel.Descriptor) {
            close(fd)
        }

        @available(*, deprecated, renamed: "write(_:value:)")
        public static func writeByte(_ fd: borrowing Kernel.Descriptor, value: UInt8 = 1) {
            write(fd, value: value)
        }

        @available(*, deprecated, renamed: "drain(_:)")
        public static func readDrain(_ fd: borrowing Kernel.Descriptor) {
            drain(fd)
        }
    }

#endif
