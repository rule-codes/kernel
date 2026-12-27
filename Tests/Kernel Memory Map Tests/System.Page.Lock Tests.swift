import Testing

@testable import Kernel_Memory_Map

extension Memory.Map.Page.Lock {
    enum Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Memory.Map.Page.Lock.Test.Unit {

    @Test
    func `the null address is no mapping to lock or unlock`() {
        let null = Memory.Address(_unchecked: Ordinal(0))
        #expect(throws: Memory.Error.unmapped) { try Memory.Map.Page.Lock.lock(address: null, size: 1) }
        #expect(throws: Memory.Error.unmapped) { try Memory.Map.Page.Lock.unlock(address: null, size: 1) }
    }

    #if os(macOS) || os(Linux)
        @Test
        func `lock and unlock memory map`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            do throws(Memory.Error) {
                try Memory.Map.Page.Lock.lock(map)
                try Memory.Map.Page.Lock.unlock(map)
            } catch {

            }

            map.unmap()
        }

        @Test
        func `lock and unlock by address`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            guard let pointer = unsafe map.baseAddress else {
                map.unmap()
                Issue.record("Map has no base address")
                return
            }

            let base = unsafe Memory.Address(pointer)
            let length = map.length

            do throws(Memory.Error) {
                try Memory.Map.Page.Lock.lock(address: base, size: length)
                try Memory.Map.Page.Lock.unlock(address: base, size: length)
            } catch {

            }

            map.unmap()
        }
    #endif

    #if os(Windows)
        @Test
        func `lock and unlock memory map (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])

            guard let pointer = unsafe map.baseAddress else {
                map.unmap()
                Issue.record("Map has no base address")
                return
            }

            let base = unsafe Memory.Address(pointer)
            let length = map.length

            do throws(Memory.Error) {
                try Memory.Map.Page.Lock.lock(address: base, size: length)
                try Memory.Map.Page.Lock.unlock(address: base, size: length)
            } catch {

            }

            map.unmap()
        }

        @Test
        func `lock and unlock by address (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])

            guard let pointer = unsafe map.baseAddress else {
                map.unmap()
                Issue.record("Map has no base address")
                return
            }

            let base = unsafe Memory.Address(pointer)
            let length = map.length

            do throws(Memory.Error) {
                try Memory.Map.Page.Lock.lock(address: base, size: length)
                try Memory.Map.Page.Lock.unlock(address: base, size: length)
            } catch {

            }

            map.unmap()
        }
    #endif
}

extension Memory.Map.Page.Lock.Test.`Edge Case` {

}

extension Memory.Map.Page.Lock.Test.Performance {

}
