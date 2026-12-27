#if !os(Windows)

    import Testing

    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.Event.Result Tests` {}

    extension `Kernel.Completion.Event.Result Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Kernel.Completion.Event.Result Tests`.Test.Unit {
        @Test
        func `positive result is success`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: 42)
            let isSuccess = result.isSuccess
            #expect(isSuccess)
        }

        @Test
        func `a negative result names the code of its failure`() {
            let failed = POSIX.Kernel.Completion.Event.Result(rawValue: -2)
            #expect(failed.failure?.code == .posix(2))
            #expect(POSIX.Kernel.Completion.Event.Result(rawValue: 2).failure == nil)
        }

        @Test
        func `zero result is success`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: 0)
            let isSuccess = result.isSuccess
            #expect(isSuccess)
        }

        @Test
        func `negative result is failure`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: -1)
            let isSuccess = result.isSuccess
            #expect(!isSuccess)
        }

        @Test
        func `value returns rawValue on success`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: 100)
            #expect(result.value == 100)
        }

        @Test
        func `value returns nil on failure`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: -22)
            #expect(result.value == nil)
        }

        @Test
        func `result is equatable`() {
            let a = POSIX.Kernel.Completion.Event.Result(rawValue: 10)
            let b = POSIX.Kernel.Completion.Event.Result(rawValue: 10)
            let c = POSIX.Kernel.Completion.Event.Result(rawValue: -1)
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.Completion.Event.Result Tests`.Test.`Edge Case` {
        @Test
        func `Int32 max is success`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: .max)
            let isSuccess = result.isSuccess
            #expect(isSuccess)
            #expect(result.value == .max)
        }

        @Test
        func `Int32 min is failure`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: .min)
            let isSuccess = result.isSuccess
            #expect(!isSuccess)
            #expect(result.value == nil)
        }

        @Test
        func `the lowest result names a failure and does not trap`() {
            #expect(POSIX.Kernel.Completion.Event.Result(rawValue: .min).failure?.code == .posix(.min))
            #expect(POSIX.Kernel.Completion.Event.Result(rawValue: .min + 1).failure?.code == .posix(.max))
        }

        @Test
        func `minus one is failure`() {
            let result = POSIX.Kernel.Completion.Event.Result(rawValue: -1)
            let isSuccess = result.isSuccess
            #expect(!isSuccess)
        }
    }

#endif
