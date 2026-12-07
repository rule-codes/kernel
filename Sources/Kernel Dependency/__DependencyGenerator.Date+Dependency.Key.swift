#if Dependency
    public import Dependency
    import Time

    #if os(Windows)
        import Microsoft_Windows_32_Kernel_Time
    #else
        import ISO_9945_Kernel_Time
    #endif

    extension __DependencyGenerator.Date: Dependency.Key {

        public static var liveValue: Self {
            Self { system() }
        }

        public static var testValue: Self {
            .constant(Time.Instant(secondsSinceUnixEpoch: 1_234_567_890))
        }

        private static func system() -> Time.Instant {
            #if os(Windows)
                Windows.`32`.Kernel.Time.realtime()
            #else
                Time.Instant.realtime()
            #endif
        }
    }
#endif
