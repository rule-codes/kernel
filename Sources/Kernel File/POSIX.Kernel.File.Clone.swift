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

                try copyContents(
                    source: srcDescriptor,
                    destination: dstDescriptor,
                    at: destination,
                    length: size,
                    range: Self.range(source:destination:length:)
                )
                return .copied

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
                try copy(from: source, to: destination, range: Self.range(source:destination:length:))

            #else
                throw Error.notSupported
            #endif
        }
    }

    #if os(Linux)
        extension POSIX.Kernel.File.Clone {

            internal static func copy(
                from source: borrowing Path.Borrowed,
                to destination: borrowing Path.Borrowed,
                range: (
                    borrowing POSIX.Kernel.Descriptor,
                    borrowing POSIX.Kernel.Descriptor,
                    ISO.`9945`.Kernel.File.Size
                ) throws(Error.Syscall) -> Void
            ) throws(POSIX.Kernel.File.Clone.Error) {
                let srcDescriptor = try openSource(source)
                let size = try getSize(source)

                let dstDescriptor = try createDestination(destination)

                try copyContents(
                    source: srcDescriptor,
                    destination: dstDescriptor,
                    at: destination,
                    length: size,
                    range: range
                )
            }

            internal static func range(
                source: borrowing POSIX.Kernel.Descriptor,
                destination: borrowing POSIX.Kernel.Descriptor,
                length: ISO.`9945`.Kernel.File.Size
            ) throws(Error.Syscall) {
                do throws(Linux.Kernel.File.Clone.Error.Syscall) {
                    try Linux.Kernel.File.Clone.CopyRange.copy(
                        source: source,
                        destination: destination,
                        length: length
                    )
                } catch {
                    switch error {
                    case .platform(let code, let operation):
                        throw .platform(code: code, operation: .init(operation))
                    }
                }
            }

            private static func copyContents(
                source: borrowing POSIX.Kernel.Descriptor,
                destination: borrowing POSIX.Kernel.Descriptor,
                at path: borrowing Path.Borrowed,
                length: ISO.`9945`.Kernel.File.Size,
                range: (
                    borrowing POSIX.Kernel.Descriptor,
                    borrowing POSIX.Kernel.Descriptor,
                    ISO.`9945`.Kernel.File.Size
                ) throws(Error.Syscall) -> Void
            ) throws(POSIX.Kernel.File.Clone.Error) {
                do throws(Error.Syscall) {
                    try range(source, destination, length)
                    return
                } catch {
                    guard case .platform(let code, _) = error, streams(after: code) else {
                        remove(path)
                        throw Error(from: error)
                    }
                }

                do throws(Error.Syscall) {
                    try stream(from: source, to: destination)
                } catch {
                    remove(path)
                    throw Error(from: error)
                }
            }

            private static func streams(after code: Error::Error.Code) -> Bool {
                code == .EXDEV || code == .ENOSYS || code == .EINVAL || code == .EOPNOTSUPP
                    || code == .ENOTSUP
            }

            private static func stream(
                from source: borrowing POSIX.Kernel.Descriptor,
                to destination: borrowing POSIX.Kernel.Descriptor
            ) throws(Error.Syscall) {
                var buffer = [UInt8](repeating: 0, count: 65_536)
                while true {
                    let read = buffer.withUnsafeMutableBytes { bytes in
                        Swift.Result { () throws(POSIX.Kernel.IO.Read.Error) -> Cardinal in
                            try unsafe POSIX.Kernel.IO.Read.read(source, into: bytes)
                        }
                    }
                    let count: Int
                    switch read {
                    case .success(let value):
                        count = Int(clamping: value)

                    case .failure(let error):
                        throw .platform(code: error.code, operation: .copy)
                    }
                    if count <= 0 {
                        return
                    }
                    let written = buffer.withUnsafeBytes { bytes in
                        Swift.Result { () throws(POSIX.Kernel.IO.Write.Error) in
                            try unsafe POSIX.Kernel.IO.Write.all(
                                destination,
                                from: UnsafeRawBufferPointer(rebasing: bytes.prefix(count))
                            )
                        }
                    }
                    if case .failure(let error) = written {
                        throw .platform(code: error.code, operation: .copy)
                    }
                }
            }

            private static func remove(_ path: borrowing Path.Borrowed) {
                do throws(POSIX.Kernel.File.Delete.Error) {
                    try POSIX.Kernel.File.Delete.delete(path)
                } catch {
                }
            }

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
