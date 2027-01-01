#if Terminal && !os(Windows)

    import Kernel_Terminal
    @_spi(Syscall) import POSIX_Kernel_Terminal
    import Standard_Library_Extensions_Test_Support
    import Testing

    #if canImport(Darwin)
        import Darwin
    #else
        import Glibc
    #endif

    @Suite(.enabled(if: isatty(0) == 0)) struct `Terminal.Mode.Raw.Token Tests` {
        @Test func `raw mode is refused on an input that is not a terminal`() {
            do throws(Terminal.Error) {
                _ = try Terminal.Mode.Raw(stream: .stdin).enter()
                Issue.record("raw mode was entered")
            } catch {
                #expect(error.operation == .enterRaw)
            }
        }

        @Test(.hang) func `a failed restore says so and stays to be restored`() throws {
            var primary: Int32 = -1
            var terminal: Int32 = -1
            try #require(unsafe openpty(&primary, &terminal, nil, nil, nil) == 0)
            defer {
                _ = close(terminal)
                _ = close(primary)
            }

            let attributes = try ISO.`9945`.Kernel.Termios.Attributes.get(fd: terminal)
            var token = Terminal.Mode.Raw.Token(stream: .stdin, previous: attributes)
            do throws(Terminal.Error) {
                try token.restore()
                Issue.record("a pipe was restored")
            } catch {
                #expect(error.operation == .exitRaw)
            }
            let restored = token.restored
            #expect(restored == false)
        }

        @Test(.hang) func `raw mode is entered once and gives the terminal back`() async {
            await #expect(processExitsWith: .success) {
                var primary: Int32 = -1
                var terminal: Int32 = -1
                try #require(unsafe openpty(&primary, &terminal, nil, nil, nil) == 0)
                try #require(dup2(terminal, 0) == 0)
                func lined() -> Bool {
                    var attributes = termios()
                    guard unsafe tcgetattr(0, &attributes) == 0 else { return false }
                    return attributes.c_lflag & tcflag_t(ICANON) != 0
                }
                try #require(lined())
                var token = try Terminal.Mode.Raw(stream: .stdin).enter()
                try #require(!lined())
                try token.restore()
                try #require(lined())

                let second = try Terminal.Mode.Raw(stream: .stdin).enter()
                try token.restore()
                try #require(!lined())
                _ = consume second
            }
        }
    }

#endif
