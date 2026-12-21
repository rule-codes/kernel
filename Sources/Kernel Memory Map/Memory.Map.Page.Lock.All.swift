public import Kernel

extension Memory.Map.Page.Lock {

    public enum All {}
}

extension Memory.Map.Page.Lock.All {

    public static var isSupported: Bool {
        #if os(Windows)
            return false
        #else
            return true
        #endif
    }
}

#if !os(Windows)
    extension Memory.Map.Page.Lock.All {

        public typealias Options = Memory.Lock.All.Options

        public static func lock(_ options: Options) throws(Memory.Error) {
            do throws(Memory.Lock.Error) {
                try Memory.Lock.lockAll(options)
            } catch {
                throw Memory.Error(from: error)
            }
        }

        public static func unlock() throws(Memory.Error) {
            do throws(Memory.Lock.Error) {
                try Memory.Lock.unlockAll()
            } catch {
                throw Memory.Error(from: error)
            }
        }
    }
#endif
