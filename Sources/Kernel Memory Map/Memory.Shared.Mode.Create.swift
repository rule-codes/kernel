public import Kernel

extension Memory.Shared.Mode {

    public enum Create {}
}

extension Memory.Shared.Mode.Create {

    public static var exclusive: Memory.Shared.Mode {
        Memory.Shared.Mode(
            access: .both,
            options: [.create, .exclusive]
        )
    }

    public static var truncate: Memory.Shared.Mode {
        Memory.Shared.Mode(
            access: .both,
            options: [.create, .truncate]
        )
    }
}
