#if os(Windows)
    public import Microsoft_Windows_32_Kernel_Clock

    extension Windows.Kernel.Lock.Acquire {

        public static func timeout(_ duration: Swift.Duration) -> Self {
            .deadline(.init(offset: Clock.Continuous.now.offset.saturated(adding: duration)))
        }
    }

#endif
