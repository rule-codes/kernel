#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public enum Error: Swift.Error, Equatable {

            case platform(Error::Error.Code)

            case submissionQueueFull

            case invalidDescriptor

            case invalidSlot

            case exhausted

            case unsupportedPlatform
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Error: Swift.Hashable {}
#endif
