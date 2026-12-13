#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Kernel_Completion
    import Testing

    extension Allocations {

        final class Receiver {
            let completion: POSIX.Kernel.Completion
            let supply: POSIX.Kernel.Completion.Buffer.Supply
            let client: POSIX.Kernel.Descriptor
            let server: POSIX.Kernel.Descriptor
            let byte: [Byte] = [Byte(0x2A)]

            init?() {
                do {
                    let completion = try POSIX.Kernel.Completion.platform()
                    let listener = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                    try POSIX.Kernel.Socket.Bind.bind(listener, address: POSIX.Kernel.Socket.Address.IPv4.loopback(port: 0))
                    try POSIX.Kernel.Socket.Listen.listen(listener)
                    let name = try POSIX.Kernel.Socket.Name.local(listener)
                    guard let port = name.address.ipv4?.port else { return nil }
                    let client = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                    try POSIX.Kernel.Socket.Connect.connect(client, address: POSIX.Kernel.Socket.Address.IPv4.loopback(port: port))
                    let accepted = try POSIX.Kernel.Socket.Accept.accept(listener)
                    self.supply = try completion.provide(group: .init(1), count: 1, size: 64)
                    self.completion = completion
                    self.client = client
                    self.server = accepted.descriptor
                } catch {
                    return nil
                }
            }

            func receive() -> Int {
                do {
                    let byte = self.byte
                    _ = try POSIX.Kernel.Socket.Send.send(client, from: byte.span)
                    try completion.submit(
                        .init(
                            opcode: .receive(address: 0, length: 0),
                            token: .init(1),
                            bufferGroup: .init(1),
                            flags: .bufferSelect
                        ),
                        target: server
                    )
                    var received: POSIX.Kernel.Completion.Event?
                    while received == nil {
                        _ = try completion.wait { event in received = event }
                    }
                    guard let event = received else { return 0 }
                    switch try supply.take(event) {
                    case .some(let buffer): return buffer.count
                    case .none: return 0
                    }
                } catch {
                    return 0
                }
            }
        }

        @Test
        func `POSIX.Kernel.Completion.Buffer.Supply.take(_:)`() {
            guard let receiver = Receiver() else { return }
            _ = receiver.receive()
            Self.record("POSIX.Kernel.Completion.Buffer.Supply.take(_:)", expected: 0) {
                Benchmark.consume(receiver.receive())
            }
        }
    }
#endif
