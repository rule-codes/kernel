#if !os(Windows)
    public import Path

    extension POSIX.Kernel.File.Direct {

        public enum Requirements: Sendable, Equatable {

            case known(Alignment)

            case unknown(reason: Reason)
        }
    }

    extension POSIX.Kernel.File.Direct.Requirements {

        public init(_ path: borrowing Path.Borrowed) {
            self = .platformDefault
        }

        internal static var platformDefault: Self {
            #if canImport(Darwin)
                .unknown(reason: .platformUnsupported)
            #elseif os(Linux)
                .unknown(reason: .sectorSizeUndetermined)
            #else
                .unknown(reason: .platformUnsupported)
            #endif
        }
    }
#endif
