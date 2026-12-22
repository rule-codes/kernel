#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.File.Direct.Requirements.Alignment {

        public struct Buffer: Sendable {
            let alignment: POSIX.Kernel.File.Direct.Requirements.Alignment
        }

        public var buffer: Buffer { Buffer(alignment: self) }
    }

    extension POSIX.Kernel.File.Direct.Requirements.Alignment.Buffer {

        public var required: Memory.Alignment { alignment.required.buffer }

        public func isAligned(_ address: Memory.Address) -> Bool {
            required.isAligned(address.bitPattern)
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Direct.Requirements.Alignment.Buffer: Swift.Equatable {}
#endif
