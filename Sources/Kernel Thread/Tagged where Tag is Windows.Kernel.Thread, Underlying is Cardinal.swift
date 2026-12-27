#if os(Windows)

    internal import Microsoft_Windows_32_Kernel_System

    extension Tagged where Tag == Windows.Kernel.Thread, Underlying == Cardinal {

        public static var available: Self {
            let online = UInt(CPU.Logical.count.underlying)
            return Self(_unchecked: Cardinal(Swift.max(online, 1)))
        }
    }

#endif
