#if !os(Windows)

    #if os(Linux)
        internal import Linux_Kernel
        internal import Linux_Kernel_Control_Group
    #endif

    extension Tagged where Tag == POSIX.Kernel.Thread, Underlying == Cardinal {

        public static var available: Self {
            let online = UInt(CPU.Logical.count.underlying)
            #if os(Linux)
                let allowed = known { () throws(Linux.Kernel.Thread.Affinity.Error) in
                    UInt(try Linux.Kernel.Thread.Affinity.cores().count)
                }
                let quota = known { () throws(Linux.Process.Error) in
                    try Linux.Control.Group.CPU.Quota(of: .current)
                }
                return Self(online: online, allowed: allowed, quota: bounds(of: quota))
            #else
                return Self(online: online, allowed: nil, quota: nil)
            #endif
        }

        #if os(Linux)
            static func known<Value, Failure: Swift.Error>(_ read: () throws(Failure) -> Value?) -> Value? {
                do throws(Failure) {
                    return try read()
                } catch {
                    return nil
                }
            }

            static func bounds(
                of quota: Linux.Control.Group.CPU.Quota?
            ) -> (runtime: Swift.Duration, period: Swift.Duration)? {
                guard let quota else { return nil }
                return (quota.runtime, quota.period)
            }
        #endif

        package init(
            online: UInt,
            allowed: UInt?,
            quota: (runtime: Swift.Duration, period: Swift.Duration)?
        ) {
            var count = online
            if let allowed, allowed < count { count = allowed }
            if let quota, quota.period > .zero,
                let processors = UInt(exactly: (quota.runtime / quota.period).rounded(.up)),
                processors < count
            {
                count = processors
            }
            self.init(_unchecked: Cardinal(Swift.max(count, 1)))
        }
    }

#endif
