#if !os(Windows)

    extension POSIX.Kernel.File.Copy {

        public enum Error: Swift.Error, Equatable {

            case sourceNotFound

            case destinationExists

            case isDirectory

            case sameItem

            case nestedItem

            case specialFile

            case permissionDenied

            case clone(POSIX.Kernel.File.Clone.Error)

            case unlink(POSIX.Kernel.File.Delete.Error)

            case attributes(POSIX.Kernel.File.Attributes.Error)

            case times(POSIX.Kernel.File.Times.Error)

            case mkdir(POSIX.Kernel.Directory.Create.Error)

            case rmdir(POSIX.Kernel.Directory.Remove.Error)

            case operation(Swift.String)
        }
    }

    extension POSIX.Kernel.File.Copy.Error: CustomStringConvertible {
        public var description: Swift.String {
            switch self {
            case .sourceNotFound:
                return "source not found"

            case .destinationExists:
                return "destination already exists"

            case .isDirectory:
                return "is a directory"

            case .sameItem:
                return "source and destination are the same item"

            case .nestedItem:
                return "source and destination are inside one another"

            case .specialFile:
                return "a named pipe, socket or device cannot be copied"

            case .permissionDenied:
                return "permission denied"

            case .clone(let e):
                return "clone error: \(e)"

            case .unlink(let e):
                return "unlink error: \(e)"

            case .attributes(let e):
                return "attributes error: \(e)"

            case .times(let e):
                return "times error: \(e)"

            case .mkdir(let e):
                return "mkdir error: \(e)"

            case .rmdir(let e):
                return "rmdir error: \(e)"

            case .operation(let message):
                return "operation failed: \(message)"
            }
        }
    }

    extension POSIX.Kernel.File.Copy.Error {

        init(from error: POSIX.Kernel.File.Clone.Error) {
            switch error {
            case .sourceNotFound: self = .sourceNotFound
            case .destinationExists: self = .destinationExists
            case .permissionDenied: self = .permissionDenied
            case .isDirectory: self = .isDirectory
            case .notSupported, .crossDevice, .platform: self = .operation("clone failed: \(error)")
            }
        }
    }

    extension POSIX.Kernel.File.Copy.Error {

        public var isSourceNotFound: Bool {
            if case .sourceNotFound = self { return true }
            return false
        }

        public var isDestinationExists: Bool {
            if case .destinationExists = self { return true }
            return false
        }

        public var isDirectory: Bool {
            if case .isDirectory = self { return true }
            return false
        }

        public var isPermissionDenied: Bool {
            if case .permissionDenied = self { return true }
            return false
        }
    }

    extension POSIX.Kernel.File.Copy.Error: Swift.Hashable {}
#endif
