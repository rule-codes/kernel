extension Memory.Allocation.Trace {
    public enum Error: Swift::Error, Sendable, Hashable {
        case unavailable
        case exhausted
    }
}
