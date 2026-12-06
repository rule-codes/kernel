public import Error

extension POSIX.Kernel.File.Clone {

    public enum Error: Swift.Error, Sendable, Equatable, CustomStringConvertible {

        case notSupported

        case crossDevice

        case sourceNotFound

        case destinationExists

        case permissionDenied

        case isDirectory

        case platform(code: Error::Error.Code, operation: Operation)
    }
}

extension POSIX.Kernel.File.Clone.Error {
    public var description: Swift.String {
        switch self {
        case .notSupported:
            return "Reflink not supported on this filesystem"

        case .crossDevice:
            return "Source and destination are on different devices"

        case .sourceNotFound:
            return "Source file not found"

        case .destinationExists:
            return "Destination already exists"

        case .permissionDenied:
            return "Permission denied"

        case .isDirectory:
            return "Source is a directory"

        case .platform(let code, let operation):
            return "Platform error \(code) during \(operation)"
        }
    }
}

extension POSIX.Kernel.File.Clone.Error {

    public init(from syscall: Syscall) {
        switch syscall {
        case .notSupported:
            self = .notSupported

        case .platform(let code, let operation):
            self.init(code: code, operation: operation)
        }
    }

    public init(code: Error::Error.Code, operation: Operation) {
        #if os(Windows)
            self = .platform(code: code, operation: operation)
        #else
            switch code {
            case _ where code == .ENOENT:
                self = .sourceNotFound

            case _ where code == .EEXIST:
                self = .destinationExists

            case _ where code == .EACCES,
                _ where code == .EPERM:
                self = .permissionDenied

            case _ where code == .EXDEV:
                self = .crossDevice

            case _ where code == .EISDIR:
                self = .isDirectory

            case _ where code == .ENOTSUP:
                self = .notSupported

            default:
                self = .platform(code: code, operation: operation)
            }
        #endif
    }
}

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    internal import Darwin_Kernel

    extension POSIX.Kernel.File.Clone.Error {

        internal init(from syscall: Darwin.Kernel.File.Clone.Error.Syscall) {
            switch syscall {
            case .notSupported:
                self = .notSupported

            case .platform(let code, let operation):
                self.init(code: code, operation: .init(operation))
            }
        }
    }

#endif

#if os(Linux)

    internal import Linux_Kernel

    extension POSIX.Kernel.File.Clone.Error {

        internal init(from syscall: Linux.Kernel.File.Clone.Error.Syscall) {
            switch syscall {
            case .platform(let code, let operation):
                self.init(code: code, operation: .init(operation))
            }
        }
    }

#endif

#if os(Windows)

    internal import Windows_Kernel_File

    extension POSIX.Kernel.File.Clone.Error {

        internal init(from syscall: Microsoft.Windows.`32`.Kernel.File.Clone.Error.Syscall) {
            self.init(Microsoft.Windows.`32`.Kernel.File.Clone.Error(from: syscall))
        }

        internal init(_ error: Microsoft.Windows.`32`.Kernel.File.Clone.Error) {
            switch error {
            case .notSupported:
                self = .notSupported

            case .crossDevice:
                self = .crossDevice

            case .sourceNotFound:
                self = .sourceNotFound

            case .destinationExists:
                self = .destinationExists

            case .permissionDenied:
                self = .permissionDenied

            case .isDirectory:
                self = .isDirectory

            case .platform(let code, let operation):
                self = .platform(code: code, operation: .init(operation))
            }
        }
    }

#endif
