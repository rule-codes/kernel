#if Terminal

    import Kernel_Terminal
    import Testing

    @Suite struct `exports Tests` {
        @Test func `a stream is a terminal exactly when its size can be read`() {
            let interactive = Terminal.Stream.stdout.interactive()
            var sized = true
            do throws(Terminal.Error) {
                _ = try Terminal.Size.query(stream: .stdout)
            } catch {
                #expect(error.operation == .querySize)
                sized = false
            }
            #expect(sized == interactive)
        }
    }

#endif
