#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.File.Direct.Requirements.Alignment {

        public struct Offset: Sendable {
            let alignment: POSIX.Kernel.File.Direct.Requirements.Alignment
        }

        public var offset: Offset { Offset(alignment: self) }
    }

    extension POSIX.Kernel.File.Direct.Requirements.Alignment.Offset {

        public var required: Memory.Alignment { alignment.required.offset }

        public func isAligned(_ offset: POSIX.Kernel.File.Offset) -> Bool {
            let mask: Int64 = required.mask()
            return offset.underlying & mask == 0
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Direct.Requirements.Alignment.Offset: Swift.Equatable {}
#endif
