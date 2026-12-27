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

        @unsafe
        public borrowing func read(
            into buffer: UnsafeMutableRawBufferPointer
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try unsafe ISO.`9945`.Kernel.IO.Read.read(descriptor, into: buffer)
            } catch {
                throw Self.failure(error)
            }
        }

        @unsafe
        public borrowing func pread(
            into buffer: UnsafeMutableRawBufferPointer,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try unsafe ISO.`9945`.Kernel.IO.Read.pread(descriptor, into: buffer, at: offset)
            } catch {
                throw Self.failure(error)
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        public borrowing func read(
            into span: inout Span<Byte>.Mutable
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try ISO.`9945`.Kernel.IO.Read.read(descriptor, into: &span)
            } catch {
                throw Self.failure(error)
            }
        }

        public borrowing func pread(
            into span: inout Span<Byte>.Mutable,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Read.Error) {
                return try ISO.`9945`.Kernel.IO.Read.pread(descriptor, into: &span, at: offset)
            } catch {
                throw Self.failure(error)
            }
        }
    }

#endif

#if !os(Windows)

    public import Either

    extension POSIX.Kernel.File.Handle {

        @unsafe
        public borrowing func write(
            from buffer: UnsafeRawBufferPointer
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try unsafe ISO.`9945`.Kernel.IO.Write.write(descriptor, from: buffer)
            } catch {
                throw Self.failure(error)
            }
        }

        @unsafe
        public borrowing func pwrite(
            from buffer: UnsafeRawBufferPointer,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try unsafe ISO.`9945`.Kernel.IO.Write.pwrite(descriptor, from: buffer, at: offset)
            } catch {
                throw Self.failure(error)
            }
        }
    }

    extension POSIX.Kernel.File.Handle {

        public borrowing func write(
            from span: Swift.Span<Byte>
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try ISO.`9945`.Kernel.IO.Write.write(descriptor, from: span)
            } catch {
                throw Self.failure(error)
            }
        }

        public borrowing func pwrite(
            from span: Swift.Span<Byte>,
            at offset: ISO.`9945`.Kernel.File.Offset
        ) throws(Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>) -> Cardinal {
            do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                return try ISO.`9945`.Kernel.IO.Write.pwrite(descriptor, from: span, at: offset)
            } catch {
                throw Self.failure(error)
            }
        }
    }

#endif

#if !os(Windows)

    public import Either

    extension POSIX.Kernel.File.Handle {

        @inlinable
        @unsafe
        public borrowing func write(
            all buffer: UnsafeRawBufferPointer
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            try unsafe Self.write(all: buffer) { remaining throws(ISO.`9945`.Kernel.IO.Write.Error) in
                try unsafe ISO.`9945`.Kernel.IO.Write.write(descriptor, from: remaining)
            }
        }

        @usableFromInline
        static func write(
            all buffer: UnsafeRawBufferPointer,
            by step: (UnsafeRawBufferPointer) throws(ISO.`9945`.Kernel.IO.Write.Error) -> Cardinal
        ) throws(Either<Self.Error, ISO.`9945`.Kernel.Interrupt>) {
            var remaining = unsafe buffer

            while unsafe !remaining.isEmpty {
                let n: Int
                do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                    n = try unsafe Int(clamping: step(remaining))
                } catch {
                    if error.code.isInterrupted, remaining.count < buffer.count { continue }
                    throw failure(error)
                }
                if n <= 0 { throw failure(ISO.`9945`.Kernel.IO.Write.Error.platform(Error::Error(code: .EIO))) }
                unsafe remaining = UnsafeRawBufferPointer(rebasing: remaining.dropFirst(n))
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

#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Handle: Swift.Equatable {}
#endif

#if !os(Windows)
    extension POSIX.Kernel.File.Handle {

        static func failure(
            _ error: ISO.`9945`.Kernel.IO.Read.Error
        ) -> Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt> {
            error.code.isInterrupted ? .right(.occurred) : .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .read))
        }

        static func failure(
            _ error: ISO.`9945`.Kernel.IO.Write.Error
        ) -> Either<POSIX.Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt> {
            error.code.isInterrupted ? .right(.occurred) : .left(POSIX.Kernel.File.Handle.Error(from: error, operation: .write))
        }
    }
#endif
