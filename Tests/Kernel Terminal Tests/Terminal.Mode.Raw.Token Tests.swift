#if Terminal && !os(Windows)

    import Kernel_Terminal
    @_spi(Syscall) import POSIX_Kernel_Terminal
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

        @Test(.timeLimit(.minutes(1))) func `a failed restore says so and stays to be restored`() throws {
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
    }

#endif
