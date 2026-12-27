#if !os(Windows)
    import Kernel
    import Kernel_Test_Support
    @testable import Kernel_Thread
    import Synchronization
    import Testing

    #if os(Linux)
        import Linux_Kernel
        import Linux_Kernel_Control_Group
    #endif

    @Suite struct `Count Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }

    extension `Count Tests`.Unit {
        typealias Count = POSIX.Kernel.Thread.Count

        @Test
        func `the available count is between 1 and the processors online`() {
            let available = Count.available
            #expect(available >= 1)
            #expect(available.underlying <= CPU.Logical.count.underlying)
        }

        @Test
        func `the smallest bound decides`() {
            #expect(Count(online: 8, allowed: nil, quota: nil) == 8)
            #expect(Count(online: 8, allowed: 3, quota: nil) == 3)
            #expect(Count(online: 2, allowed: 3, quota: nil) == 2)
            #expect(Count(online: 8, allowed: 6, quota: (.milliseconds(400), .milliseconds(100))) == 4)
            #expect(Count(online: 8, allowed: 3, quota: (.milliseconds(400), .milliseconds(100))) == 3)
        }

        #if os(Linux)
            @Test
            func `a quota of one and a half processors gives 2`() throws {
                let fixture = "150000 100000\n"
                let quota = try #require(try Linux.Control.Group.CPU.Quota(maximum: fixture))
                #expect(Count(online: 8, allowed: 8, quota: (quota.runtime, quota.period)) == 2)
            }

            @Test
            func `a limit that is absent or cannot be read does not count`() throws {
                #expect(Count.bounds(of: nil) == nil)
                let quota = try #require(Count.bounds(of: .init(runtime: .seconds(3), period: .seconds(1))))
                #expect(quota == (.seconds(3), .seconds(1)))
                #expect(Count.known { 3 } == 3)
                #expect(Count.known { () throws(CancellationError) -> Int in throw CancellationError() } == nil)
            }

            @Test
            func `a thread with an affinity of one processor reads 1`() throws {
                let processor = try #require(try Linux.Kernel.Thread.Affinity.cores().min())
                let available = Atomic<UInt>(0)
                let handle = try POSIX.Kernel.Thread.spawn {
                    do throws(POSIX.Kernel.Thread.Affinity.Error) {
                        try POSIX.Kernel.Thread.Affinity.apply(.cores([processor]))
                    } catch {
                        return
                    }
                    available.store(UInt(Count.available.underlying), ordering: .releasing)
                }
                try handle.join()
                #expect(available.load(ordering: .acquiring) == 1)
            }
        #endif
    }

    extension `Count Tests`.`Edge Case` {
        typealias Count = POSIX.Kernel.Thread.Count

        @Test
        func `the count is never below 1`() {
            #expect(Count(online: 0, allowed: nil, quota: nil) == 1)
            #expect(Count(online: 4, allowed: 0, quota: nil) == 1)
            #expect(Count(online: 4, allowed: 4, quota: (.milliseconds(1), .milliseconds(100))) == 1)
        }

        @Test
        func `a quota without a period does not count`() {
            #expect(Count(online: 4, allowed: nil, quota: (.milliseconds(100), .zero)) == 4)
        }
    }
#endif

#if os(Windows)
    import Kernel
    import Kernel_Thread
    import Testing

    @Suite struct `Count Tests` {
        @Suite struct Unit {}
    }

    extension `Count Tests`.Unit {
        typealias Count = Windows.Kernel.Thread.Count

        @Test
        func `the available count is between 1 and the processors online`() {
            let available = Count.available
            #expect(available >= 1)
            #expect(available.underlying <= CPU.Logical.count.underlying)
        }
    }
#endif
