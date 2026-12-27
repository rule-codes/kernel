#if !os(Windows)

    extension POSIX.Kernel.Lock.Acquire {

        public static func timeout(_ duration: Swift.Duration) -> Self {
            .deadline(.init(offset: Clock.Monotonic.now.offset.saturated(adding: duration)))
        }
    }

#endif
