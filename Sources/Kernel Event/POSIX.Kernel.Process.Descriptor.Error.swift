#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    extension POSIX.Kernel.Process.Descriptor {

        @frozen
        public enum Error: Swift.Error, Sendable, Equatable, Hashable {

            case create(Error::Error.Code)

            case interrupted
        }
    }
#endif
