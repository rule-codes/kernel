import Kernel
import Testing

extension Kernel.Test.Unit {
    @Test
    func `Kernel gives the wall clock`() {
        let now = Time.Instant.realtime()
        #expect(now.seconds > 1_700_000_000)
    }
}
