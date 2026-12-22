#if !os(Windows)
    @_spi(Internal) public import Tagged

    extension Tagged where Tag == POSIX.Kernel.Event, Underlying == UInt {

        @inlinable
        public static func descriptor(_ value: Int32) -> Self {
            Self(_unchecked: UInt(bitPattern: Int(value)))
        }
    }
#endif
