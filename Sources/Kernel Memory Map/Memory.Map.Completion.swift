public import Kernel

extension Memory.Map {

    public enum Completion: Sendable, Equatable, Hashable {
        case awaited
        case scheduled
    }
}
