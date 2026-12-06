extension POSIX.Kernel.File.Clone.Error {

    public enum Operation: Swift.String, Sendable, Equatable {
        case clonefile
        case copyfile
        case ficlone
        case copyFileRange
        case duplicateExtents
        case statfs
        case stat
        case copy
    }
}

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    internal import Darwin_Kernel

    extension POSIX.Kernel.File.Clone.Error.Operation {

        internal init(_ operation: Darwin.Kernel.File.Clone.Error.Operation) {
            switch operation {
            case .clonefile:
                self = .clonefile

            case .copyfile:
                self = .copyfile

            case .ficlone:
                self = .ficlone

            case .copyFileRange:
                self = .copyFileRange

            case .duplicateExtents:
                self = .duplicateExtents

            case .statfs:
                self = .statfs

            case .stat:
                self = .stat

            case .copy:
                self = .copy
            }
        }
    }

#endif

#if os(Linux)

    internal import Linux_Kernel

    extension POSIX.Kernel.File.Clone.Error.Operation {

        internal init(_ operation: Linux.Kernel.File.Clone.Error.Operation) {
            switch operation {
            case .statfs:
                self = .statfs

            case .stat:
                self = .stat

            case .ficlone:
                self = .ficlone

            case .copyFileRange:
                self = .copyFileRange
            }
        }
    }

#endif

#if os(Windows)

    internal import Windows_Kernel_File

    extension POSIX.Kernel.File.Clone.Error.Operation {

        internal init(_ operation: Microsoft.Windows.`32`.Kernel.File.Clone.Error.Operation) {
            switch operation {
            case .clonefile:
                self = .clonefile

            case .copyfile:
                self = .copyfile

            case .ficlone:
                self = .ficlone

            case .copyFileRange:
                self = .copyFileRange

            case .duplicateExtents:
                self = .duplicateExtents

            case .statfs:
                self = .statfs

            case .stat:
                self = .stat

            case .copy:
                self = .copy
            }
        }
    }

#endif
