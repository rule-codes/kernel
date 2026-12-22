#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Capability {
        public struct Direct: Sendable {
            let capability: POSIX.Kernel.File.Direct.Capability
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Direct.Capability.Direct: Swift.Equatable {}
#endif
