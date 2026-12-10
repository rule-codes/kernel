#if os(Windows)

    public import Path

    extension Windows.Kernel.File.Move {

        public static func exclusive(
            from oldPath: borrowing Path.Borrowed,
            to newPath: borrowing Path.Borrowed
        ) throws(Error) {
            try unsafe oldPath.withUnsafePointer { oldPtr throws(Error) in
                try unsafe newPath.withUnsafePointer { newPtr throws(Error) in
                    try move(from: oldPtr, to: newPtr, options: [])
                }
            }
        }
    }

#endif
