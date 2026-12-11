#if !os(Windows)
    public import Standard_Library_Extensions_Span

    extension POSIX.Kernel.File {

        // UNFROZEN: a record of the open file's state that gains fields as handles grow.
        public struct Handle: ~Copyable, Sendable {

            public let descriptor: POSIX.Kernel.Descriptor

            public let direct: POSIX.Kernel.File.Direct.Mode.Resolved

            public let requirements: POSIX.Kernel.File.Direct.Requirements

            public init(
                descriptor: consuming POSIX.Kernel.Descriptor,
                direct: POSIX.Kernel.File.Direct.Mode.Resolved,
                requirements: POSIX.Kernel.File.Direct.Requirements
            ) {
                self.descriptor = descriptor
                self.direct = direct
                self.requirements = requirements
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        public typealias Error = ISO.`9945`.Kernel.File.Handle.Error

        public typealias Operation = ISO.`9945`.Kernel.File.Handle.Operation

        public init(
            descriptor: consuming POSIX.Kernel.Descriptor,
            mode direct: POSIX.Kernel.File.Direct.Mode.Resolved,
            requirements: POSIX.Kernel.File.Direct.Requirements
        ) {
            self.init(descriptor: descriptor, direct: direct, requirements: requirements)
        }
    }

#endif

#if !os(Windows)

    extension POSIX.Kernel.File.Handle {

        public consuming func close() throws(ISO.`9945`.Kernel.Close.Error) {
            try ISO.`9945`.Kernel.Close.close(self.descriptor)
        }
    }

#endif

#if !os(Windows)

    public import Either

    extension POSIX.Kernel.File.Handle {

        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: read(2) fills memory the caller has not initialized; a MutableSpan describes only initialized bytes.
        public borrowing func read(
            into buffer: UnsafeMutableRawBufferPointer
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try unsafe Int(clamping: ISO.`9945`.Kernel.IO.Read.read(descriptor, into: buffer))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .read))
            }
        }

        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: read(2) fills memory the caller has not initialized; a MutableSpan describes only initialized bytes.
        public borrowing func pread(
            into buffer: UnsafeMutableRawBufferPointer,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try unsafe Int(clamping: ISO.`9945`.Kernel.IO.Read.pread(descriptor, into: buffer, at: offset))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .read))
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        public borrowing func read(
            into span: inout Span<Byte>.Mutable
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try Int(clamping: ISO.`9945`.Kernel.IO.Read.read(descriptor, into: &span))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .read))
            }
        }

        public borrowing func pread(
            into span: inout Span<Byte>.Mutable,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try Int(clamping: ISO.`9945`.Kernel.IO.Read.pread(descriptor, into: &span, at: offset))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .read))
            }
        }
    }

#endif

#if !os(Windows)

    public import Either

    extension POSIX.Kernel.File.Handle {

        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: write(2) sends caller memory as given, such as a C or mapped buffer; the Span overload beside it serves Swift-owned memory.
        public borrowing func write(
            from buffer: UnsafeRawBufferPointer
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try unsafe Int(clamping: ISO.`9945`.Kernel.IO.Write.write(descriptor, from: buffer))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .write))
            }
        }

        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: write(2) sends caller memory as given, such as a C or mapped buffer; the Span overload beside it serves Swift-owned memory.
        public borrowing func pwrite(
            from buffer: UnsafeRawBufferPointer,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try unsafe Int(clamping: ISO.`9945`.Kernel.IO.Write.pwrite(descriptor, from: buffer, at: offset))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .write))
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        public borrowing func write(
            from span: Swift.Span<Byte>
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try Int(clamping: ISO.`9945`.Kernel.IO.Write.write(descriptor, from: span))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .write))
            }
        }

        public borrowing func pwrite(
            from span: Swift.Span<Byte>,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Int {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try Int(clamping: ISO.`9945`.Kernel.IO.Write.pwrite(descriptor, from: span, at: offset))
            } catch {
                if error.code.isInterrupted {
                    throw .right(.occurred)
                }
                throw .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .write))
            }
        }
    }

#endif

#if !os(Windows)

    public import Either

    extension POSIX.Kernel.File.Handle {

        @inlinable
        // swift-linter:disable:next unsafe pointer in public signature
        // REASON: write(2) sends caller memory as given, such as a C or mapped buffer; the Span overload beside it serves Swift-owned memory.
        public borrowing func write(
            all buffer: UnsafeRawBufferPointer
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            guard let baseAddress = buffer.baseAddress else {
                return
            }

            var written = 0
            let total = buffer.count

            while written < total {
                // SAFETY: write(2) takes a raw pointer; this is the unwritten tail of the caller's buffer.
                let remaining = unsafe UnsafeRawBufferPointer(
                    start: baseAddress.advanced(by: written),
                    count: total - written
                )
                let n: Int
                do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                    n = try unsafe Int(clamping: ISO.`9945`.Kernel.IO.Write.write(descriptor, from: remaining))
                } catch {
                    if error.code.isInterrupted {
                        if written > 0 { continue }
                        throw .right(.occurred)
                    }
                    throw .left(Self.Error(from: error, operation: .write))
                }
                if n == 0 {

                    throw .left(
                        Self.Error(
                            from: ISO.`9945`.Kernel.IO.Write.Error.platform(
                                Error::Error(code: .EIO)
                            ),
                            operation: .write
                        )
                    )
                }
                written += n
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        @inlinable
        public borrowing func write(
            all span: Swift.Span<Byte>
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            try span.withUnsafeBytes {
                (buffer: UnsafeRawBufferPointer) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) in
                try unsafe write(all: buffer)
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        @available(*, deprecated, renamed: "write(all:)")
        @inlinable
        public borrowing func writeAll(
            from buffer: UnsafeRawBufferPointer
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            try unsafe write(all: buffer)
        }

        @available(*, deprecated, renamed: "write(all:)")
        @inlinable
        public borrowing func writeAll(
            from span: Swift.Span<Byte>
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            try write(all: span)
        }
    }

#endif
