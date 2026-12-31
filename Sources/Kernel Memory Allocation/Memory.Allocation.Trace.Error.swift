extension Memory.Allocation.Trace {
    public enum Error: Swift::Error, Hashable {
        case unavailable
        case exhausted
    }
}
