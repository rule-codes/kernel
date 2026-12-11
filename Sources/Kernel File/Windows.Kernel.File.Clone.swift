#if os(Windows)
    public import Path

    extension Windows.Kernel.File {

        @frozen public enum Clone {}
    }

    extension Windows.Kernel.File.Clone {

        public typealias Behavior = Microsoft.Windows.`32`.Kernel.File.Clone.Behavior

        public typealias Result = Microsoft.Windows.`32`.Kernel.File.Clone.Result

        public typealias Error = Microsoft.Windows.`32`.Kernel.File.Clone.Error
    }

    extension Windows.Kernel.File.Clone {

        public static func clone(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed,
            behavior: Behavior
        ) throws(Windows.Kernel.File.Clone.Error) -> Result {
            switch behavior {
            case .reflinkOrFail:
                throw .notSupported

            case .reflinkOrCopy, .copyOnly:
                do throws(Microsoft.Windows.`32`.Kernel.File.Clone.Error.Syscall) {
                    try Microsoft.Windows.`32`.Kernel.File.Copy.file(source: source, destination: destination)
                } catch {
                    throw Windows.Kernel.File.Clone.Error(from: error)
                }
                return .copied
            }
        }
    }
#endif
