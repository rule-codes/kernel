#if !os(Windows)

    #if os(Linux)
        internal import Linux_Kernel
        internal import Linux_Kernel_Control_Group
    #endif

    extension Tagged where Tag == POSIX.Kernel.Thread, Underlying == Cardinal {

        public static var available: Self {
            let online = UInt(CPU.Logical.count.underlying)
            #if os(Linux)
                var allowed: UInt?
                do throws(Linux.Kernel.Thread.Affinity.Error) {
                    allowed = UInt(try Linux.Kernel.Thread.Affinity.cores().count)
                } catch {}
                var quota: (runtime: Swift.Duration, period: Swift.Duration)?
                do throws(Linux.Process.Error) {
                    if let read = try Linux.Control.Group.CPU.Quota(of: .current) {
                        quota = (read.runtime, read.period)
                    }
                } catch {}
                return Self(online: online, allowed: allowed, quota: quota)
            #else
                return Self(online: online, allowed: nil, quota: nil)
            #endif
        }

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
