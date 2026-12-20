#if !os(Windows)

    public import Kernel
    public import Kernel_Event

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

        public static func poll<Failure: Swift.Error>(
            until deadline: Clock.Continuous.Deadline,
            into events: inout [POSIX.Kernel.Event],
            _ poll: (Clock.Continuous.Deadline, inout [POSIX.Kernel.Event]) throws(Failure) -> Cardinal
        ) throws(Failure) -> Cardinal {
            while true {
                let count = try poll(deadline, &events)
                if count != 0 || deadline.remaining(at: Clock.Continuous.now) == .zero {
                    return count
                }
            }
        }

        public static func poll(
            _ source: borrowing POSIX.Kernel.Event.Source,
            until deadline: Clock.Continuous.Deadline,
            into events: inout [POSIX.Kernel.Event]
        ) throws(POSIX.Kernel.Event.Driver.Error) -> Cardinal {
            try poll(until: deadline, into: &events) { deadline, events throws(POSIX.Kernel.Event.Driver.Error) -> Cardinal in
                try source.poll(deadline: deadline, into: &events)
            }
        }
    }

#endif
