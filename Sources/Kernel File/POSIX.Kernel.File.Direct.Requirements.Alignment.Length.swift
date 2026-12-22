#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.File.Direct.Requirements.Alignment {

        public struct Length: Sendable {
            let alignment: POSIX.Kernel.File.Direct.Requirements.Alignment
        }

        public var length: Length { Length(alignment: self) }
    }

    extension POSIX.Kernel.File.Direct.Requirements.Alignment.Length {

        public var required: Memory.Alignment { alignment.required.length }

        public func isValid(_ length: POSIX.Kernel.File.Size) -> Bool {
            let mask: Int64 = required.mask()
            return length.underlying & mask == 0
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Direct.Requirements.Alignment.Length: Swift.Equatable {}
#endif
