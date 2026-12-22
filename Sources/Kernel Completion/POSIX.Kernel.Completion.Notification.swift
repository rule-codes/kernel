#if !os(Windows)
    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        public import POSIX_Kernel_Descriptor
    #endif

    extension POSIX.Kernel.Completion {

        public struct Notification: ~Copyable {

            public let descriptor: POSIX.Kernel.Descriptor

            public init(descriptor: consuming POSIX.Kernel.Descriptor) {
                self.descriptor = descriptor
            }
        }
    }

    import POSIX_Kernel_File

    extension POSIX.Kernel.Completion.Notification {

        public borrowing func wait() {
            var counter: UInt64 = 0
            while true {
                let result = withUnsafeMutableBytes(of: &counter) { buf -> Bool in
                    do throws(POSIX.Kernel.IO.Read.Error) {
                        _ = try unsafe POSIX.Kernel.IO.Read.read(descriptor, into: buf)
                        return true
                    } catch {
                        return false
                    }
                }
                if result { return }

                POSIX.Kernel.Thread.yield()
            }
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Notification: Swift.Sendable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Completion.Notification: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Completion.Notification: Swift.Hashable {}
#endif
