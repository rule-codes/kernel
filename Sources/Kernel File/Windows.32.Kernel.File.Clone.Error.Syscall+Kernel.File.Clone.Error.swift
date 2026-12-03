#if os(Windows)

    internal import Windows_Kernel_File

    extension Kernel.File.Clone.Error {

        internal init(from syscall: Windows.`32`.Kernel.File.Clone.Error.Syscall) {
            self.init(Windows.`32`.Kernel.File.Clone.Error(from: syscall))
        }

        internal init(_ error: Windows.`32`.Kernel.File.Clone.Error) {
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
