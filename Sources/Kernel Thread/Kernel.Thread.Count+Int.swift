extension Int {

    @inlinable
    public init(_ count: Kernel.Thread.Count) {
        guard let value = Int(exactly: count.underlying.rawValue) else {
            preconditionFailure("Thread count is not representable as Int")
        }
        self = value
    }
}
