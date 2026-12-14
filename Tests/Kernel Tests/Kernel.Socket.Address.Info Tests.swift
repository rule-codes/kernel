import Kernel
import Testing

#if !os(Windows)

    extension POSIX.Kernel.Socket.Address.Info {
        @Suite
        struct Test {
        }
    }

    extension POSIX.Kernel.Socket.Address.Info.Test {
        @Suite struct Get {}
    }

    extension POSIX.Kernel.Socket.Address.Info.Test.Get {
        @Test
        func `get(host:) resolves localhost through the unified Kernel surface`()
            throws(POSIX.Kernel.Socket.Address.Info.Error)
        {

            let hints = POSIX.Kernel.Socket.Address.Info.Hints()
            let list = try POSIX.Kernel.Socket.Address.Info.List.get(
                host: "localhost",
                hints: hints
            )
            _ = consume list
        }
    }

#endif
