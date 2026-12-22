#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.File.Direct.Requirements {

        public struct Alignment: Sendable, Equatable {

            let required: (buffer: Memory.Alignment, offset: Memory.Alignment, length: Memory.Alignment)

            public init(
                buffer: Memory.Alignment,
                offset: Memory.Alignment,
                length: Memory.Alignment
            ) {
                self.required = (buffer, offset, length)
            }

            public init(uniform alignment: Memory.Alignment) {
                self.required = (alignment, alignment, alignment)
            }
        }
    }

    extension POSIX.Kernel.File.Direct.Requirements.Alignment {

        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.required == rhs.required
        }
    }
#endif
