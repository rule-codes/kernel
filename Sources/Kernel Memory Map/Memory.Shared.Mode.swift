public import Kernel

extension Memory.Shared {

    public struct Mode: Sendable, Equatable {

        public let access: Memory.Shared.Access

        public let options: Memory.Shared.Options

        public let permissions: Kernel.File.Permissions

        public init(
            access: Memory.Shared.Access,
            permissions: Kernel.File.Permissions = .ownerReadWrite,
            options: Memory.Shared.Options = []
        ) {
            self.access = access
            self.options = options
            self.permissions = permissions
        }
    }
}

extension Memory.Shared.Mode {

    public static let read = Self(access: .read)

    public static var create: Create.Type { Create.self }
}

extension Memory.Shared.Mode: ExpressibleByArrayLiteral {

    public init(arrayLiteral elements: Memory.Shared.Access...) {
        var read = false
        var write = false
        for element in elements {
            if element.read { read = true }
            if element.write { write = true }
        }
        self.init(access: Memory.Shared.Access(read: read, write: write))
    }
}

extension Memory.Shared.Mode: Swift.Hashable {}
