import Either
import Error
import Kernel
import Kernel_Test_Support
import Testing

@testable import Kernel_File

extension Kernel.File.Handle {
    enum Test {
        @Suite struct Unit {}
    }
}

extension Kernel.File.Handle.Test.Unit {

    @Test(.timeLimit(.minutes(1)))
    func `the mode initializer keeps the descriptor, mode and requirements`() throws {
        let pathString = Kernel.Temporary.path(prefix: "handle")
        defer { Kernel.Temporary.remove(pathString) }

        try Path.scope(pathString) { path in
            let fd = try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
            let handle = Kernel.File.Handle(
                descriptor: fd,
                mode: .buffered,
                requirements: .unknown(reason: .platformUnsupported)
            )
            let valid = handle.descriptor.isValid
            #expect(valid)
            #expect(handle.direct == .buffered)
            #expect(handle.requirements == .unknown(reason: .platformUnsupported))
        }
    }
}
#if !os(Windows)

    extension Kernel.File.Handle.Test.Unit {

        @Test(.timeLimit(.minutes(1)))
        func `bytes written through a handle are read back at their offsets`() throws {
            let pathString = Kernel.Temporary.path(prefix: "handle-io")
            defer { Kernel.Temporary.remove(pathString) }

            try Path.scope(pathString) { path in
                let fd = try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
                let handle = Kernel.File.Handle(
                    descriptor: fd,
                    mode: .buffered,
                    requirements: .unknown(reason: .platformUnsupported)
                )
                let text: [Byte] = [1, 2, 3, 4].map { Byte(UInt8($0)) }
                try handle.write(all: text.span)
                try text.withUnsafeBytes { try unsafe handle.write(all: $0) }
                _ = try handle.write(from: text.span)
                _ = try text.withUnsafeBytes { try unsafe handle.write(from: $0) }
                _ = try handle.pwrite(from: text.span, at: 16)
                _ = try text.withUnsafeBytes { try unsafe handle.pwrite(from: $0, at: 20) }

                var positioned = [Byte](repeating: Byte(UInt8(0)), count: 8)
                var positionedSpan = positioned.mutableSpan
                let count = try handle.pread(into: &positionedSpan, at: 16)
                #expect(count == 8)
                #expect(positioned == text + text)

                var raw = [Byte](repeating: Byte(UInt8(0)), count: 4)
                _ = try raw.withUnsafeMutableBytes { try unsafe handle.pread(into: $0, at: 4) }
                #expect(raw == text)

                var rest = [Byte](repeating: Byte(UInt8(0)), count: 4)
                var restSpan = rest.mutableSpan
                _ = try handle.read(into: &restSpan)
                #expect(rest == text)
                _ = try rest.withUnsafeMutableBytes { try unsafe handle.read(into: $0) }
                #expect(rest == text)

                try handle.close()
            }
        }
    }

#endif
#if !os(Windows)

    extension Kernel.File.Handle.Test.Unit {

        typealias Failure = Either<Kernel.File.Handle.Error, ISO.`9945`.Kernel.Interrupt>
        typealias Written = Result<Cardinal, Kernel.IO.Write.Error>

        static func write(_ count: Int, by outcomes: [Written]) -> (sizes: [Int], failure: Failure?) {
            var sizes: [Int] = []
            let bytes = [UInt8](repeating: 1, count: count)
            let failure = bytes.withUnsafeBytes { buffer -> Failure? in
                do throws(Failure) {
                    try unsafe Kernel.File.Handle.write(all: buffer) { rest throws(Kernel.IO.Write.Error) in
                        let outcome = outcomes[sizes.count]
                        sizes.append(rest.count)
                        return try outcome.get()
                    }
                    return nil
                } catch {
                    return error
                }
            }
            return (sizes, failure)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a handle of no file cannot be closed`() {
            #expect(throws: ISO.`9945`.Kernel.Close.Error.self) {
                try Kernel.File.Handle(
                    descriptor: .invalid,
                    mode: .buffered,
                    requirements: .unknown(reason: .invalidHandle)
                )
                .close()
            }
        }

        @Test
        func `a write goes on until every byte is written`() {
            #expect(Self.write(10, by: [.success(4), .success(6)]) == ([10, 6], nil))
            #expect(Self.write(0, by: []) == ([], nil))
        }

        @Test
        func `an interrupted write says so only while nothing is written`() {
            let interrupted = Written.failure(.platform(Error::Error(code: .EINTR)))
            #expect(Self.write(10, by: [interrupted]) == ([10], .right(.occurred)))
            #expect(Self.write(10, by: [.success(4), interrupted, .success(6)]) == ([10, 6, 6], nil))
        }

        @Test
        func `a write that takes nothing or fails ends the call`() {
            let failed = Kernel.IO.Write.Error.platform(Error::Error(code: .EIO))
            let reported = Failure.left(Kernel.File.Handle.Error(from: failed, operation: .write))
            #expect(Self.write(10, by: [.success(4), .success(0)]) == ([10, 6], reported))
            #expect(Self.write(10, by: [.failure(failed)]) == ([10], reported))
        }

        @Test(.timeLimit(.minutes(1)))
        func `an interrupted read and write are told apart from failed ones`() {
            #expect(Kernel.File.Handle.failure(Kernel.IO.Read.Error.platform(Error::Error(code: .EINTR))) == .right(.occurred))
            #expect(Kernel.File.Handle.failure(Kernel.IO.Write.Error.platform(Error::Error(code: .EINTR))) == .right(.occurred))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a handle that is only written refuses a read and the other way round`() throws {
            let file = try Kernel.File.Test.temporary(content: "text")
            try Path.scope(file.path) { path in
                let writer = try Kernel.File.open(path, configuration: .init(mode: .write))
                let reader = try Kernel.File.open(path, configuration: .init(mode: .read))
                var bytes = [Byte](repeating: Byte(UInt8(0)), count: 4)
                let text = bytes
                #expect(throws: Failure.self) { _ = try bytes.withUnsafeMutableBytes { try unsafe writer.read(into: $0) } }
                #expect(throws: Failure.self) { _ = try bytes.withUnsafeMutableBytes { try unsafe writer.pread(into: $0, at: 0) } }
                #expect(throws: Failure.self) {
                    var span = bytes.mutableSpan
                    _ = try writer.read(into: &span)
                }
                #expect(throws: Failure.self) {
                    var span = bytes.mutableSpan
                    _ = try writer.pread(into: &span, at: 0)
                }
                #expect(throws: Failure.self) { _ = try text.withUnsafeBytes { try unsafe reader.write(from: $0) } }
                #expect(throws: Failure.self) { _ = try text.withUnsafeBytes { try unsafe reader.pwrite(from: $0, at: 0) } }
                #expect(throws: Failure.self) { _ = try reader.write(from: text.span) }
                #expect(throws: Failure.self) { _ = try reader.pwrite(from: text.span, at: 0) }
            }
            Kernel.File.Test.delete(file)
        }
    }

#endif
