import Kernel
import Kernel_Test_Support
import Kernel_Thread
import Testing

extension Kernel.Lock.Acquire {
    enum Test {
        @Suite struct Unit {}
    }
}

extension Kernel.Lock.Acquire.Test.Unit {

    @Test(.timeLimit(.minutes(1)))
    func `timeout is a deadline after now`() {
        #if os(Windows)
            let before = Clock.Continuous.now
        #else
            let before = Clock.Monotonic.now
        #endif
        guard case .deadline(let instant) = Kernel.Lock.Acquire.timeout(.seconds(5)) else {
            Issue.record("timeout did not give a deadline")
            return
        }
        #expect(instant > before)
    }
}
