import Kernel
import Kernel_Test_Support
import Standard_Library_Extensions_Test_Support
import Testing

@testable import Kernel_Thread

extension Kernel.Lock.Acquire {
    enum Test {
        @Suite struct Unit {}
    }
}

extension Kernel.Lock.Acquire.Test.Unit {

    @Test(.hang)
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

    @Test(.hang)
    func `a timeout longer than a clock can tell is the last deadline there is`() {
        guard case .deadline(let last) = Kernel.Lock.Acquire.timeout(Swift.Duration(attoseconds: .max)),
            case .deadline(let past) = Kernel.Lock.Acquire.timeout(.seconds(-1_000_000_000))
        else {
            Issue.record("timeout did not give a deadline")
            return
        }
        #expect(last.offset == Swift.Duration(attoseconds: .max))
        #expect(past < last)
        let least = Swift.Duration(attoseconds: .min)
        #expect(least.saturated(adding: .seconds(-1)) == least)
        #expect(least.saturated(adding: .seconds(1)) == least + .seconds(1))
    }
}
