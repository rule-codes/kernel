import Kernel
import Kernel_Test_Support
import Testing

extension POSIX.Kernel.Lock.Acquire {
    enum Test {
        @Suite struct Unit {}
    }
}

extension POSIX.Kernel.Lock.Acquire.Test.Unit {

    @Test
    func `timeout is a deadline after now`() {
        let before = Clock.Continuous.now
        guard case .deadline(let instant) = POSIX.Kernel.Lock.Acquire.timeout(.seconds(5)) else {
            Issue.record("timeout did not give a deadline")
            return
        }
        #expect(instant > before)
    }
}
