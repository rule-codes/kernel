extension Kernel.Thread {

    public static func run<Value>(_ options: Spawn.Options, _ body: () -> Value) throws(Kernel.Thread.Error) -> Value {
        var value: Value?
        try withoutActuallyEscaping(body) { body throws(Kernel.Thread.Error) in
            // SAFETY: the thread alone writes `value`, and it is read only after the join.
            nonisolated(unsafe) let store = { value = body() }
            try spawn(options) { unsafe store() }.join()
        }
        guard let value else { preconditionFailure("the thread ended before its body did") }
        return value
    }
}
