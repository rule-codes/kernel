#if !os(Windows)

    extension POSIX.Kernel.Lock.Acquire {

        public static func timeout(_ duration: Swift.Duration) -> Self {
            .deadline(.init(offset: Clock.Continuous.now.offset + duration))
        }
    }

#endif
