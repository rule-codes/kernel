#if !os(Windows)
    #if os(Linux)

        import Linux_Kernel

        extension Linux.Kernel.Time.Specification {

            init(_ instant: Clock.Continuous.Instant) {
                let (seconds, attoseconds) = instant.offset.components
                let nanoseconds = attoseconds / 1_000_000_000
                guard seconds > 0 || nanoseconds > 0 else {
                    self.init(seconds: 0, nanoseconds: 1)
                    return
                }
                self.init(seconds: seconds, nanoseconds: nanoseconds)
            }
        }

    #endif
#endif
