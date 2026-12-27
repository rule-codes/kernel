public import Kernel

extension Memory.Map.Page {

    public enum Lock {}
}

extension Memory.Map.Page.Lock {

    public static func lock(
        address: Memory.Address,
        size: Memory.Address.Count
    ) throws(Memory.Error) {
        guard let pointer = unsafe address.pointer else { throw .unmapped }
        do throws(Memory.Lock.Error) {
            try unsafe Memory.Lock.lock(address: pointer, length: size)
        } catch {
            throw Memory.Error(from: error)
        }
    }

    public static func unlock(
        address: Memory.Address,
        size: Memory.Address.Count
    ) throws(Memory.Error) {
        guard let pointer = unsafe address.pointer else { throw .unmapped }
        do throws(Memory.Lock.Error) {
            try unsafe Memory.Lock.unlock(address: pointer, length: size)
        } catch {
            throw Memory.Error(from: error)
        }
    }
}

extension Memory.Map.Page.Lock {

    public static func lock(_ map: borrowing Memory.Map) throws(Memory.Error) {
        guard let base = map.mappingBaseAddress else {
            throw .unmapped
        }
        try lock(address: base, size: map.length)
    }

    public static func unlock(_ map: borrowing Memory.Map) throws(Memory.Error) {
        guard let base = map.mappingBaseAddress else {
            throw .unmapped
        }
        try unlock(address: base, size: map.length)
    }
}
