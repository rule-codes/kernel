import Testing

@testable import Kernel_Memory_Map

extension Memory {
    enum Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension Memory.Test.Unit {

}

extension Memory.Test.`Edge Case` {

}
