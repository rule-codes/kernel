#if !os(Windows)

    public import Kernel

    extension POSIX.Kernel.File {

        public enum Test {

            public struct Error: Swift.Error, Sendable {
                public init() {}
            }

            public struct Temporary: ~Copyable, Sendable {
                public let path: Swift.String
                public let descriptor: POSIX.Kernel.Descriptor

                public init(path: Swift.String, descriptor: consuming POSIX.Kernel.Descriptor) {
                    self.path = path
                    self.descriptor = descriptor
                }
            }

            public static func temporary(prefix: Swift.String = "io-test") throws(Error) -> Temporary {
                let pathString = POSIX.Kernel.Temporary.path(prefix: prefix)
                do throws(Path.String.Error<POSIX.Kernel.File.Open.Error>) {
                    let fd = try Path.scope(pathString) { path throws(POSIX.Kernel.File.Open.Error) in
                        try POSIX.Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .ownerReadWrite, options: [.create, .truncate, .exclusive])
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
                do throws(Path.String.Error<POSIX.Kernel.File.Delete.Error>) {
                    try Path.scope(tempFile.path) { p throws(POSIX.Kernel.File.Delete.Error) in
                        try POSIX.Kernel.File.Delete.delete(p)
                    }
                } catch {
                }
            }

            public enum Failure<Body: Swift.Error>: Swift.Error {
                case setup
                case body(Body)
            }

            public static func scope<R, E: Swift.Error>(
                content: Swift.String? = nil,
                prefix: Swift.String = "io-test",
                _ body: (borrowing Path.Borrowed, borrowing POSIX.Kernel.File.Descriptor) throws(E) -> R
            ) throws(Failure<E>) -> R {
                let pathString = POSIX.Kernel.Temporary.path(prefix: prefix)
                do throws(Path.String.Error<Failure<E>>) {
                    return try Path.scope(pathString) { path throws(Failure<E>) in
                        let fd: POSIX.Kernel.Descriptor
                        do throws(POSIX.Kernel.File.Open.Error) {
                            fd = try POSIX.Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .ownerReadWrite, options: [.create, .truncate, .exclusive])
                        } catch {
                            throw .setup
                        }
                        defer {
                            do throws(POSIX.Kernel.File.Delete.Error) {
                                try POSIX.Kernel.File.Delete.delete(path)
                            } catch {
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
                to descriptor: borrowing POSIX.Kernel.Descriptor
            ) throws(Error) {
                let written = Array(content.utf8).withUnsafeBytes { buffer in
                    do throws(POSIX.Kernel.IO.Write.Error) {
                        try unsafe POSIX.Kernel.IO.Write.all(descriptor, from: buffer)
                        return true
                    } catch {
                        return false
                    }
                }
                guard written else { throw Error() }
            }
        }
    }

    extension POSIX.Kernel.File.Test {
    }

#endif
