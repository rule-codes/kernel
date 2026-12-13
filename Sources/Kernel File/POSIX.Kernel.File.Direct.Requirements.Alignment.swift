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

    extension POSIX.Kernel.File.Direct.Requirements.Alignment {
    }

    extension POSIX.Kernel.File.Direct.Requirements.Alignment {

        public func validate(
            buffer bufferAddress: Memory.Address,
            offset fileOffset: POSIX.Kernel.File.Offset,
            length transferLength: POSIX.Kernel.File.Size
        ) -> POSIX.Kernel.File.Direct.Error? {
            if !buffer.isAligned(bufferAddress) {
                return .misalignedBuffer(
                    address: bufferAddress,
                    required: buffer.required
                )
            }
            if !offset.isAligned(fileOffset) {
                return .misalignedOffset(
                    offset: fileOffset.underlying,
                    required: offset.required
                )
            }
            if !length.isValid(transferLength) {
                return .invalidLength(
                    length: Int(transferLength),
                    requiredMultiple: length.required
                )
            }
            return nil
        }
    }
#endif
