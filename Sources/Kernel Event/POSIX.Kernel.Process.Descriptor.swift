#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    #if os(Linux)
        import Linux_Kernel
    #else
        import Darwin_Kernel
    #endif

    extension POSIX.Kernel.Process {

        @frozen
        public struct Descriptor: ~Copyable, Sendable {

            @usableFromInline
            let descriptor: POSIX.Kernel.Descriptor

            @usableFromInline
            init(descriptor: consuming POSIX.Kernel.Descriptor) {
                self.descriptor = descriptor
            }
        }
    }

    extension POSIX.Kernel.Process.Descriptor {

        public static func create(
            pid: POSIX.Kernel.Process.ID
        ) throws(POSIX.Kernel.Process.Descriptor.Error) -> POSIX.Kernel.Process.Descriptor {
            #if os(Linux)
                let process: Linux.Kernel.Process.Descriptor
                do throws(Linux.Kernel.Process.Descriptor.Error) {
                    process = try Linux.Kernel.Process.Descriptor.create(pid: pid)
                } catch {
                    throw POSIX.Kernel.Process.Descriptor.Error(error)
                }
            #else
                let process: Darwin.Kernel.Process.Descriptor
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    process = try Darwin.Kernel.Process.Descriptor.create(pid: pid)
                } catch {
                    throw POSIX.Kernel.Process.Descriptor.Error(error)
                }
            #endif
            return POSIX.Kernel.Process.Descriptor(descriptor: POSIX.Kernel.Descriptor(consume process))
        }
    }

    extension POSIX.Kernel.Descriptor {

        public init(_ processDescriptor: consuming POSIX.Kernel.Process.Descriptor) {
            self = processDescriptor.descriptor
        }
    }

    extension POSIX.Kernel.Process.Descriptor {

        public consuming func close() {
            _ = consume self
        }
    }
#endif

#if (os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux))
    extension POSIX.Kernel.Process.Descriptor: Swift.Equatable {}
#endif
#if (os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux))
    extension POSIX.Kernel.Process.Descriptor: Swift.Hashable {}
#endif
