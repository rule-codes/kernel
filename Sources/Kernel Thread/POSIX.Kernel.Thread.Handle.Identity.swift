#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    public import POSIX_Kernel_Thread

    #if os(Linux)
        internal import Linux_Kernel
    #else
        internal import Darwin_Kernel
    #endif

    extension POSIX.Kernel.Thread.Handle.Identity {

        public var name: Swift.String? {
            #if os(Linux)
                do throws(Linux.Kernel.Thread.Name.Error) {
                    return try Linux.Kernel.Thread.Name(of: self).description
                } catch {
                    return nil
                }
            #else
                do throws(Darwin.Kernel.Thread.Name.Error) {
                    return try Darwin.Kernel.Thread.Name(threadBitPattern: bitPattern).description
                } catch {
                    return nil
                }
            #endif
        }
    }

#endif
