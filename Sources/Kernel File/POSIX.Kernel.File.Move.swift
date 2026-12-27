#if !os(Windows)
    public import Path
#endif

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Darwin_Kernel
#elseif os(Linux)
    internal import Linux_Kernel
#endif

#if !os(Windows)

    extension POSIX.Kernel.File.Move {

        public static func exclusive(
            from oldPath: borrowing Path.Borrowed,
            to newPath: borrowing Path.Borrowed
        ) throws(Error) {
            try exclusive { () throws(ISO.`9945`.Kernel.File.Rename.Error) in
                #if os(Linux)
                    try Linux.Kernel.File.Rename.noClobber(from: oldPath, to: newPath)
                #else
                    try ISO.`9945`.Kernel.File.Move.noClobber(from: oldPath, to: newPath)
                #endif
            }
        }

        static func exclusive(
            by rename: () throws(ISO.`9945`.Kernel.File.Rename.Error) -> Void
        ) throws(Error) {
            while true {
                do throws(ISO.`9945`.Kernel.File.Rename.Error) {
                    return try rename()
                } catch {
                    switch error {
                    case .exists:
                        throw .exists

                    case .notSupported:
                        throw .notSupported

                    case .permission:
                        throw .permission

                    case .platform(let code):
                        if code.isInterrupted { continue }
                        throw Error(code: code)
                    }
                }
            }
        }
    }

#endif
