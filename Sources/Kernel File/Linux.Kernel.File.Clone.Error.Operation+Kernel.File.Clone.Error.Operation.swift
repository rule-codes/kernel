#if os(Linux)

    internal import Linux_Kernel_File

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
