#if !os(Windows)
    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        public import POSIX_Kernel_Descriptor
    #endif

    extension POSIX.Kernel {

        public enum Failure: Swift.Error, Sendable, Equatable {

            case path(Path.Resolution.Error)

            case handle(POSIX.Kernel.Descriptor.Validity.Error)

            case io(POSIX.Kernel.IO.Error)

            case lock(POSIX.Kernel.Lock.Error)

            case memory(Memory.Allocation.Error)

            case permission(POSIX.Kernel.Permission.Error)

            case space(POSIX.Kernel.Storage.Error)

            case signal(POSIX.Kernel.Signal.Error)

            case blocking(POSIX.Kernel.IO.Blocking.Error)

            case platform(Error::Error)
        }
    }

    extension POSIX.Kernel.Failure: CustomStringConvertible {
        public var description: Swift.String {
            switch self {
            case .path(let error):
                return "path: \(error)"

            case .handle(let error):
                return "handle: \(error)"

            case .io(let error):
                return "io: \(error)"

            case .lock(let error):
                return "lock: \(error)"

            case .memory(let error):
                return "memory: \(error)"

            case .permission(let error):
                return "permission: \(error)"

            case .space(let error):
                return "space: \(error)"

            case .signal(let error):
                return "signal: \(error)"

            case .blocking(let error):
                return "blocking: \(error)"

            case .platform(let error):
                return "\(error)"
            }
        }
    }

    extension POSIX.Kernel.Failure {
        public init?(
            _ code: Error::Error.Code
        ) {

            if let e = Path.Resolution.Error(code: code) {
                self = .path(e)
                return
            }
            if let e = POSIX.Kernel.Permission.Error(code: code) {
                self = .permission(e)
                return
            }
            if let e = POSIX.Kernel.Descriptor.Validity.Error(code: code) {
                self = .handle(e)
                return
            }
            if let e = POSIX.Kernel.Signal.Error(code: code) {
                self = .signal(e)
                return
            }
            if let e = POSIX.Kernel.IO.Blocking.Error(code: code) {
                self = .blocking(e)
                return
            }
            if let e = POSIX.Kernel.Storage.Error(code: code) {
                self = .space(e)
                return
            }
            if let e = Memory.Allocation.Error(code: code) {
                self = .memory(e)
                return
            }
            if let e = POSIX.Kernel.IO.Error(code: code) {
                self = .io(e)
                return
            }
            if let e = POSIX.Kernel.Lock.Error(code: code) {
                self = .lock(e)
                return
            }
            return nil
        }
    }

    extension POSIX.Kernel.Failure {

        public static func message(for code: Error::Error.Code) -> Swift.String? {
            code.posixMessage
        }
    }
#endif
