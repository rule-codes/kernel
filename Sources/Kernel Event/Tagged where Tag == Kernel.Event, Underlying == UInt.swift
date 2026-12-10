#if !os(Windows)
    @_spi(Internal) public import Tagged

    @_spi(Syscall) public import POSIX_Kernel_Descriptor

    extension Tagged where Tag == POSIX.Kernel.Event, Underlying == UInt {

        @inlinable
        public static func descriptor(_ value: Int32) -> Self {
            Self(_unchecked: UInt(bitPattern: Int(value)))
        }

        @available(*, deprecated, message: "rewrite: Kernel.Event.ID.descriptor($0)")
        @inlinable
        public init(_ value: Int32) {
            self = .descriptor(value)
        }
    }

    extension Tagged where Tag == POSIX.Kernel.Event, Underlying == UInt {

        public static func descriptor(_ descriptor: borrowing POSIX.Kernel.Descriptor) -> Self {
            Self(_unchecked: UInt(bitPattern: Int(descriptor._rawValue)))
        }

        @available(*, deprecated, message: "rewrite: Kernel.Event.ID.descriptor($0)")
        public init(descriptor: borrowing POSIX.Kernel.Descriptor) {
            self = .descriptor(descriptor)
        }
    }
#endif
