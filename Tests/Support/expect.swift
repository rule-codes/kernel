import Testing

public func expect<E: Swift.Error, R>(
    thrown validate: (E) -> Void,
    from body: () throws(E) -> R
) {
    do throws(E) {
        _ = try body()
        Issue.record("Expected error to be thrown")
    } catch {
        validate(error)
    }
}

@available(*, deprecated, renamed: "expect(thrown:from:)")
public func expectThrows<E: Swift.Error, R>(
    _ validate: (E) -> Void,
    from body: () throws(E) -> R
) {
    expect(thrown: validate, from: body)
}
