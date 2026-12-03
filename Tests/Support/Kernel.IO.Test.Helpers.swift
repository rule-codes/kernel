#if !os(Windows)

    public import Kernel

    public enum KernelIOTest {

        public struct TempFileError: Swift.Error, Sendable {
            public init() {}
        }

        public struct TempFile: ~Copyable, Sendable {
            public let path: Swift.String
            public let descriptor: Kernel.Descriptor

            public init(path: Swift.String, descriptor: consuming Kernel.Descriptor) {
                self.path = path
                self.descriptor = descriptor
            }
        }

        public static func createTempFile(prefix: Swift.String = "io-test") throws(TempFileError) -> TempFile {
            let pathString = Kernel.Temporary.filePath(prefix: prefix)
            do throws(Path.String.Error<Kernel.File.Open.Error>) {
                let fd = try Path.scope(pathString) { path throws(Kernel.File.Open.Error) in
                    try Kernel.File.Open.open(
                        path: path,
                        mode: .readWrite,
                        options: [.create, .truncate, .exclusive],
                        permissions: .ownerReadWrite
                    )
                }
                return TempFile(path: pathString, descriptor: fd)
            } catch {
                throw TempFileError()
            }
        }

        public static func createTempFileWithContent(
            _ content: Swift.String,
            prefix: Swift.String = "io-test"
        ) throws(TempFileError) -> TempFile {
            let tempFile = try createTempFile(prefix: prefix)
            try write(content, to: tempFile.descriptor)
            return tempFile
        }

        public static func cleanupTempFile(_ tempFile: borrowing TempFile) {
            do throws(Path.String.Error<Kernel.File.Delete.Error>) {
                try Path.scope(tempFile.path) { p throws(Kernel.File.Delete.Error) in
                    try Kernel.File.Delete.delete(p)
                }
            } catch {
                // The file may already be gone; cleanup has nothing to report.
            }
        }

        /// A failure of `withTempFile`: the temporary file could not be made, or the body threw.
        public enum Failure<Body: Swift.Error>: Swift.Error {
            case setup
            case body(Body)
        }

        public static func withTempFile<R, E: Swift.Error>(
            prefix: Swift.String = "io-test",
            _ body: (borrowing Path.Borrowed, borrowing Kernel.Descriptor) throws(E) -> R
        ) throws(Failure<E>) -> R {
            try withTempFileForHandle(prefix: prefix, body)
        }

        public static func withTempFile<R, E: Swift.Error>(
            content: Swift.String,
            prefix: Swift.String = "io-test",
            _ body: (borrowing Path.Borrowed, borrowing Kernel.Descriptor) throws(E) -> R
        ) throws(Failure<E>) -> R {
            try withTempFileForHandle(content: content, prefix: prefix, body)
        }

        public static func withTempFileForHandle<R, E: Swift.Error>(
            content: Swift.String? = nil,
            prefix: Swift.String = "handle-test",
            _ body: (borrowing Path.Borrowed, borrowing Kernel.File.Descriptor) throws(E) -> R
        ) throws(Failure<E>) -> R {
            let pathString = Kernel.Temporary.filePath(prefix: prefix)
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
                        do throws(TempFileError) {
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
        ) throws(TempFileError) {
            let written = Array(content.utf8).withUnsafeBytes { buffer in
                do throws(POSIX.Kernel.IO.Write.Error) {
                    try unsafe POSIX.Kernel.IO.Write.writeAll(descriptor, from: buffer)
                    return true
                } catch {
                    return false
                }
            }
            guard written else { throw TempFileError() }
        }
    }

#endif
