#if !os(Windows)
    extension POSIX.Kernel.Event.Driver {

        public enum Error: Swift.Error, Sendable, Equatable {

            case platform(Error::Error.Code)

            case invalidDescriptor

            case notRegistered

            case unsupportedPlatform
        }
    }
#endif
