#if os(Windows)

    public import Windows_Kernel_Thread

    extension Windows.Kernel.Thread.Spawn {

        public struct Options: Sendable, Equatable, Hashable {

            public var name: Swift.String?

            public var stack: Stack?

            public var priority: Priority?

            public init(
                name: Swift.String? = nil,
                stack: Stack? = nil,
                priority: Priority? = nil
            ) {
                self.name = name
                self.stack = stack
                self.priority = priority
            }
        }
    }

    extension Windows.Kernel.Thread.Spawn.Options {

        public typealias Priority = Windows.Kernel.Thread.Priority
    }

    extension Windows.Kernel.Thread.Spawn.Options {

        @usableFromInline
        static func cut(_ name: Swift.String, to limit: Int) -> Swift.String {
            var result = ""
            var length = 0
            for character in name {
                if character.utf8.contains(0) { break }
                let size = character.utf8.count
                guard length + size <= limit else { break }
                result.append(character)
                length += size
            }
            return result
        }
    }
#endif
