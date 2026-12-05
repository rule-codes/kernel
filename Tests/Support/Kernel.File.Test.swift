#if !os(Windows)

    public import Kernel

    @available(*, deprecated, renamed: "Kernel.File.Test")
    public typealias KernelIOTest = Kernel.File.Test

    extension Kernel.File {

        public enum Test {

            public struct Error: Swift.Error, Sendable {
                public init() {}
            }

            public struct Temporary: ~Copyable, Sendable {
                public let path: Swift.String
                public let descriptor: Kernel.Descriptor

                public init(path: Swift.String, descriptor: consuming Kernel.Descriptor) {
                    self.path = path
                    self.descriptor = descriptor
                }
            }

            public static func temporary(prefix: Swift.String = "io-test") throws(Error) -> Temporary {
                let pathString = Kernel.Temporary.path(prefix: prefix)
                do throws(Path.String.Error<Kernel.File.Open.Error>) {
                    let fd = try Path.scope(pathString) { path throws(Kernel.File.Open.Error) in
                        try Kernel.File.Open.open(
                            path: path,
                            mode: .readWrite,
                            options: [.create, .truncate, .exclusive],
                            permissions: .ownerReadWrite
                        )
                    }
                    return Temporary(path: pathString, descriptor: fd)
                } catch {
                    throw Error()
                }
            }

            public static func temporary(
                content: Swift.String,
                prefix: Swift.String = "io-test"
            ) throws(Error) -> Temporary {
                let tempFile = try temporary(prefix: prefix)
                try write(content, to: tempFile.descriptor)
                return tempFile
            }

            public static func delete(_ tempFile: borrowing Temporary) {
                do throws(Path.String.Error<Kernel.File.Delete.Error>) {
                    try Path.scope(tempFile.path) { p throws(Kernel.File.Delete.Error) in
                        try Kernel.File.Delete.delete(p)
                    }
                } catch {
                    // The file may already be gone; cleanup has nothing to report.
                }
            }

            /// A failure of `scope(content:prefix:_:)`: the temporary file could not be made, or the body threw.
            public enum Failure<Body: Swift.Error>: Swift.Error {
                case setup
                case body(Body)
            }

            /// Runs `body` with a new temporary file, holding `content` when it is given, and deletes the file after.
            public static func scope<R, E: Swift.Error>(
                content: Swift.String? = nil,
                prefix: Swift.String = "io-test",
                _ body: (borrowing Path.Borrowed, borrowing Kernel.File.Descriptor) throws(E) -> R
            ) throws(Failure<E>) -> R {
                let pathString = Kernel.Temporary.path(prefix: prefix)
                do throws(Path.String.Error<Failure<E>>) {
                    return try Path.scope(pathString) { path throws(Failure<E>) in
                        let fd: Kernel.Descriptor
                        do throws(Kernel.File.Open.Error) {
                            fd = try Kernel.File.Open.open(
                                path: path,
                                mode: .readWrite,
                                options: [.create, .truncate, .exclusive],
                                permissions: .ownerReadWrite
                            )
                        } catch {
                            throw .setup
                        }
                        defer {
                            do throws(Kernel.File.Delete.Error) {
                                try Kernel.File.Delete.delete(path)
                            } catch {
                                // The body may have removed the file; cleanup has nothing to report.
                            }
                        }
                        if let content {
                            do throws(Error) {
                                try write(content, to: fd)
                            } catch {
                                throw .setup
                            }
                        }
                        do throws(E) {
                            return try body(path, fd)
                        } catch {
                            throw .body(error)
                        }
                    }
                } catch {
                    switch error {
                    case .conversion: throw .setup
                    case .body(let failure): throw failure
                    }
                }
            }

            private static func write(
                _ content: Swift.String,
                to descriptor: borrowing Kernel.Descriptor
            ) throws(Error) {
                let written = Array(content.utf8).withUnsafeBytes { buffer in
                    do throws(POSIX.Kernel.IO.Write.Error) {
                        try unsafe POSIX.Kernel.IO.Write.writeAll(descriptor, from: buffer)
                        return true
                    } catch {
                        return false
                    }
                }
                guard written else { throw Error() }
            }
        }

    }

    extension Kernel.File.Test {

        @available(*, deprecated, renamed: "Error")
        public typealias TempFileError = Kernel.File.Test.Error

        @available(*, deprecated, renamed: "Temporary")
        public typealias TempFile = Temporary

        @available(*, deprecated, renamed: "temporary(prefix:)")
        public static func createTempFile(prefix: Swift.String = "io-test") throws(Error) -> Temporary {
            try temporary(prefix: prefix)
        }

        @available(*, deprecated, renamed: "temporary(content:prefix:)")
        public static func createTempFileWithContent(
            _ content: Swift.String,
            prefix: Swift.String = "io-test"
        ) throws(Error) -> Temporary {
            try temporary(content: content, prefix: prefix)
        }

        @available(*, deprecated, renamed: "delete(_:)")
        public static func cleanupTempFile(_ tempFile: borrowing Temporary) {
            delete(tempFile)
        }

        @available(*, deprecated, renamed: "scope(prefix:_:)")
        public static func withTempFile<R, E: Swift.Error>(
            prefix: Swift.String = "io-test",
            _ body: (borrowing Path.Borrowed, borrowing Kernel.Descriptor) throws(E) -> R
        ) throws(Failure<E>) -> R {
            try scope(prefix: prefix, body)
        }

        @available(*, deprecated, renamed: "scope(content:prefix:_:)")
        public static func withTempFile<R, E: Swift.Error>(
            content: Swift.String,
            prefix: Swift.String = "io-test",
            _ body: (borrowing Path.Borrowed, borrowing Kernel.Descriptor) throws(E) -> R
        ) throws(Failure<E>) -> R {
            try scope(content: content, prefix: prefix, body)
        }

        @available(*, deprecated, renamed: "scope(content:prefix:_:)")
        public static func withTempFileForHandle<R, E: Swift.Error>(
            content: Swift.String? = nil,
            prefix: Swift.String = "handle-test",
            _ body: (borrowing Path.Borrowed, borrowing Kernel.File.Descriptor) throws(E) -> R
        ) throws(Failure<E>) -> R {
            try scope(content: content, prefix: prefix, body)
        }
    }

#endif
