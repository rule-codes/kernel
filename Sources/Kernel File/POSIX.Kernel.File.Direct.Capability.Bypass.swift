#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Capability {
        public struct Bypass: Sendable {
            let capability: POSIX.Kernel.File.Direct.Capability
        }
    }
#endif
