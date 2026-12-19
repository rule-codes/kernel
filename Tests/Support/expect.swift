#if canImport(Testing) && compiler(>=6)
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
#endif
