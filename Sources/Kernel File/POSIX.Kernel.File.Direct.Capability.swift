#if !os(Windows)
    extension POSIX.Kernel.File.Direct {

        public enum Capability: Sendable, Equatable {

            case directSupported(Requirements.Alignment)

            case uncachedOnly

            case bufferedOnly
        }
    }

    extension POSIX.Kernel.File.Direct.Capability {

        public var direct: Direct { Direct(capability: self) }

    }

    extension POSIX.Kernel.File.Direct.Capability.Direct {

        public var isSupported: Bool {
            if case .directSupported = capability { return true }
            return false
        }
    }

    extension POSIX.Kernel.File.Direct.Capability {

        public var bypass: Bypass { Bypass(capability: self) }

    }

    extension POSIX.Kernel.File.Direct.Capability.Bypass {

        public var isSupported: Bool {
            switch capability {
            case .directSupported, .uncachedOnly:
                return true

            case .bufferedOnly:
                return false
            }
        }
    }

    extension POSIX.Kernel.File.Direct.Capability {

        public var alignment: POSIX.Kernel.File.Direct.Requirements.Alignment? {
            if case .directSupported(let alignment) = self {
                return alignment
            }
            return nil
        }
    }
#endif
