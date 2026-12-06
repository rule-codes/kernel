#if !os(Windows)
    public import Standard_Library_Extensions_Span

    extension POSIX.Kernel.File {

        @frozen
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

#if os(Windows)

    extension Kernel.File.Handle {

        public init(
            descriptor: consuming Kernel.Descriptor,
            mode direct: Kernel.File.Direct.Mode.Resolved,
            requirements: Kernel.File.Direct.Requirements
        ) {

            switch requirements {
            case .known(let alignment):
                self.init(
                    descriptor: descriptor,
                    direct: {
                        switch direct {
                        case .direct: .direct

                        case .uncached: .uncached

                        case .buffered: .buffered
                        }
                    }(),
                    requirements: .known(
                        .init(
                            bufferAlignment: alignment.buffer.required,
                            offsetAlignment: alignment.offset.required,
                            lengthMultiple: alignment.length.required
                        )
                    )
                )

            case .unknown(let reason):
                self.init(
                    descriptor: descriptor,
                    direct: {
                        switch direct {
                        case .direct: .direct

                        case .uncached: .uncached

                        case .buffered: .buffered
                        }
                    }(),
                    requirements: .unknown(
                        reason: {
                            switch reason {
                            case .platformUnsupported: .platformUnsupported

                            case .sectorSizeUndetermined: .sectorSizeUndetermined

                            case .filesystemUnsupported: .filesystemUnsupported

                            case .invalidHandle: .invalidHandle
                            }
                        }()
                    )
                )
            }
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

        /// Writes every byte of `buffer`, retrying short writes.
        ///
        /// An interruption before any byte is written throws `.right(.occurred)`, so the whole
        /// call can be repeated. Once some bytes are written, an interruption is retried instead,
        /// because the caller could not tell how many bytes reached the file.
        @inlinable
        public borrowing func write(
            all buffer: UnsafeRawBufferPointer
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            guard let baseAddress = buffer.baseAddress else {
                return
            }

            var written = 0
            let total = buffer.count

            while written < total {
                // WHY: write(2) takes a raw pointer; this is the unwritten tail of the caller's buffer.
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
