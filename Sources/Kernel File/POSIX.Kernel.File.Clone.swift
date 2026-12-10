#if !os(Windows)
    public import Path

    extension POSIX.Kernel.File {
        public enum Clone {}
    }

    extension POSIX.Kernel.File.Clone.Capability {

        public static func probe(at path: borrowing Path) -> POSIX.Kernel.File.Clone.Capability {
            _ = path
            return .none
        }

        @available(*, deprecated, renamed: "probe(at:)")
        public static func probeDefault(at path: borrowing Path) -> POSIX.Kernel.File.Clone.Capability {
            probe(at: path)
        }
    }

    #if os(macOS)
        internal import Darwin_Kernel
    #elseif os(Linux)
        internal import Linux_Kernel
    #endif

    extension POSIX.Kernel.File.Clone {

        public static func clone(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed,
            behavior: Behavior
        ) throws(POSIX.Kernel.File.Clone.Error) -> Result {
            switch behavior {
            case .reflinkOrFail:
                return try cloneReflinkOnly(from: source, to: destination)

            case .reflinkOrCopy:
                return try cloneWithFallback(from: source, to: destination)

            case .copyOnly:
                try copyOnly(from: source, to: destination)
                return .copied
            }
        }
    }

    extension POSIX.Kernel.File.Clone {

        private static func cloneReflinkOnly(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Clone.Error) -> Result {
            #if os(macOS)
                let cloned: Bool
                do throws(Darwin.Kernel.File.Clone.Error.Syscall) {
                    cloned = try Darwin.Kernel.File.Clone.Clonefile.attempt(
                        source: source,
                        destination: destination
                    )
                } catch {
                    throw Error(from: error)
                }
                if cloned {
                    return .reflinked
                }
                throw Error.notSupported

            #elseif os(Linux)

                let srcDescriptor = try openSource(source)
                let dstDescriptor = try createDestination(destination)

                let cloned: Bool
                do throws(Linux.Kernel.File.Clone.Error.Syscall) {
                    cloned = try Linux.Kernel.File.Clone.Ficlone.attempt(
                        source: srcDescriptor,
                        destination: dstDescriptor
                    )
                } catch {

                    do throws(POSIX.Kernel.File.Delete.Error) {
                        try POSIX.Kernel.File.Delete.delete(destination)
                    } catch {
                    }
                    throw Error(from: error)
                }
                if cloned {
                    return .reflinked
                }

                do throws(POSIX.Kernel.File.Delete.Error) {
                    try POSIX.Kernel.File.Delete.delete(destination)
                } catch {
                }
                throw Error.notSupported

            #else
                throw Error.notSupported
            #endif
        }

        private static func cloneWithFallback(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Clone.Error) -> Result {
            #if os(macOS)

                var cloned = false
                do throws(Darwin.Kernel.File.Clone.Error.Syscall) {
                    cloned = try Darwin.Kernel.File.Clone.Clonefile.attempt(
                        source: source,
                        destination: destination
                    )
                } catch {
                    cloned = false
                }

                if cloned {
                    return .reflinked
                }

                do throws(Darwin.Kernel.File.Clone.Error.Syscall) {
                    try Darwin.Kernel.File.Clone.Copyfile.clone(
                        source: source,
                        destination: destination
                    )
                    return .copied
                } catch {
                    throw Error(from: error)
                }

            #elseif os(Linux)
                let srcDescriptor = try openSource(source)
                let size = try getSize(source)

                let dstDescriptor = try createDestination(destination)

                var reflinked = false
                do throws(Linux.Kernel.File.Clone.Error.Syscall) {
                    reflinked = try Linux.Kernel.File.Clone.Ficlone.attempt(
                        source: srcDescriptor,
                        destination: dstDescriptor
                    )
                } catch {
                    reflinked = false
                }

                if reflinked {
                    return .reflinked
                }

                do throws(Linux.Kernel.File.Clone.Error.Syscall) {
                    try Linux.Kernel.File.Clone.CopyRange.copy(
                        source: srcDescriptor,
                        destination: dstDescriptor,
                        length: size
                    )
                    return .copied
                } catch {

                    do throws(POSIX.Kernel.File.Delete.Error) {
                        try POSIX.Kernel.File.Delete.delete(destination)
                    } catch {
                    }
                    throw Error(from: error)
                }

            #else
                throw Error.notSupported
            #endif
        }

        private static func copyOnly(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Clone.Error) {
            #if os(macOS)
                do throws(Darwin.Kernel.File.Clone.Error.Syscall) {
                    try Darwin.Kernel.File.Clone.Copyfile.data(
                        source: source,
                        destination: destination
                    )
                } catch {
                    throw Error(from: error)
                }

            #elseif os(Linux)
                let srcDescriptor = try openSource(source)
                let size = try getSize(source)

                let dstDescriptor = try createDestination(destination)

                do throws(Linux.Kernel.File.Clone.Error.Syscall) {
                    try Linux.Kernel.File.Clone.CopyRange.copy(
                        source: srcDescriptor,
                        destination: dstDescriptor,
                        length: size
                    )
                } catch {

                    do throws(POSIX.Kernel.File.Delete.Error) {
                        try POSIX.Kernel.File.Delete.delete(destination)
                    } catch {
                    }
                    throw Error(from: error)
                }

            #else
                throw Error.notSupported
            #endif
        }
    }

    #if os(Linux)
        extension POSIX.Kernel.File.Clone {
            private static func openSource(
                _ path: borrowing Path.Borrowed
            ) throws(POSIX.Kernel.File.Clone.Error) -> POSIX.Kernel.Descriptor {
                do throws(POSIX.Kernel.File.Open.Error) {
                    return try POSIX.Kernel.File.Open.open(
                        path: path,
                        mode: .read,
                        permissions: 0,
                        options: []
                    )
                } catch {
                    if case .path(.notFound) = error {
                        throw Error.sourceNotFound
                    }
                    throw Error.notSupported
                }
            }

            private static func createDestination(
                _ path: borrowing Path.Borrowed
            ) throws(POSIX.Kernel.File.Clone.Error) -> POSIX.Kernel.Descriptor {
                do throws(POSIX.Kernel.File.Open.Error) {
                    return try POSIX.Kernel.File.Open.open(
                        path: path,
                        mode: .write,
                        permissions: .standard,
                        options: [.create, .exclusive]
                    )
                } catch {
                    if case .path(.exists) = error {
                        throw Error.destinationExists
                    }
                    throw Error.notSupported
                }
            }

            private static func getSize(
                _ path: borrowing Path.Borrowed
            ) throws(POSIX.Kernel.File.Clone.Error) -> ISO.`9945`.Kernel.File.Size {
                do throws(Linux.Kernel.File.Clone.Error.Syscall) {
                    return try Linux.Kernel.File.Clone.Metadata.size(at: path)
                } catch {
                    throw Error.notSupported
                }
            }
        }
    #endif
#endif
