import Testing

public func expectThrows<E: Swift.Error, R>(
    _ validate: (E) -> Void,
    from body: () throws(E) -> R
) {
    do throws(E) {
        _ = try body()
        Issue.record("Expected error to be thrown")
    } catch {
        validate(error)
    }
}
