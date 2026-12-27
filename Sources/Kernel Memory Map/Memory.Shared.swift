public import Kernel

#if !os(Windows)

    extension Memory.Shared {

        public static func open(
            name: Swift.String,
            mode: Mode
        ) throws(Memory.Error) -> Kernel.Descriptor {

            var fd: Kernel.Descriptor? = nil
            var failure = Memory.Shared.Error.open(.EINVAL)
            if !name.utf8.contains(0) {
                name.withCString { namePtr in
                    do throws(Self.Error) {
                        fd = try unsafe Self.open(
                            name: namePtr,
                            access: mode.access,
                            permissions: mode.permissions,
                            options: mode.options
                        )
                    } catch {
                        failure = error
                    }
                }
            }
            guard let fd else { throw Memory.Error(from: failure) }
            return fd
        }

        public static func unlink(name: Swift.String) throws(Memory.Error) {
            guard !name.utf8.contains(0) else { throw .shared(.unlink(.EINVAL)) }
            var unlinkError: Memory.Shared.Error?
            name.withCString { namePtr in
                do throws(Self.Error) {
                    try unsafe Self.unlink(name: namePtr)
                } catch {
                    unlinkError = error
                }
            }
            if let unlinkError {
                throw Memory.Error(from: unlinkError)
            }
        }
    }

#endif

#if os(Windows)

    extension Memory.Shared {

        public static func open(
            name: Swift.String,
            size: Kernel.File.Size,
            mode: Mode
        ) throws(Memory.Error) -> Kernel.Descriptor {
            do throws(Self.Error) {
                return try Self.open(
                    name: name,
                    size: size,
                    access: mode.access,
                    options: mode.options
                )
            } catch {
                throw Memory.Error(from: error)
            }
        }

        public static func open(
            name: Swift.String,
            mode: Mode
        ) throws(Memory.Error) -> Kernel.Descriptor {
            do throws(Self.Error) {
                return try Self.open(
                    name: name,
                    access: mode.access
                )
            } catch {
                throw Memory.Error(from: error)
            }
        }

        public static func close(
            _ descriptor: consuming Kernel.Descriptor
        ) throws(Kernel.Close.Error) {
            try Kernel.Close.close(descriptor)
        }
    }

#endif
