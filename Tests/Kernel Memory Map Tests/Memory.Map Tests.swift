import Kernel
import Kernel_Test_Support
@_spi(MemoryInternal) import Memory
import Testing

@testable import Kernel_Memory_Map

#if os(Linux)
    import Foundation
#endif

extension Memory.Map {
    enum Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Memory.Map.Test.Unit {

    #if os(macOS) || os(Linux)
        @Test
        func `anonymous mapping creates valid region`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            let isMapped = map.isMapped
            let length = map.length
            let hasBase = unsafe map.baseAddress != nil

            map.unmap()

            #expect(isMapped)
            #expect(length == 4096)
            #expect(hasBase)
        }

        @Test
        func `anonymous mapping read/write`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            try map.store(Byte(bitPattern: 42), at: 0)
            try map.store(Byte(bitPattern: 123), at: 100)

            let byte0 = try map[0]
            let byte100 = try map[100]

            map.unmap()

            #expect(byte0 == Byte(bitPattern: 42))
            #expect(byte100 == Byte(bitPattern: 123))
        }

        @Test
        func `anonymous mapping default access is read/write`() throws {
            let map = try Memory.Map(anonymousLength: 4096)

            let access = map.access

            map.unmap()

            #expect(access.allows.read)
            #expect(access.allows.write)
        }

        @Test
        func `anonymous mapping read-only`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: .read)

            let access = map.access
            let noMutableBase = unsafe map._mutableBaseAddress == nil

            map.unmap()

            #expect(access.allows.read)
            #expect(!access.allows.write)
            #expect(noMutableBase)
        }

        @Test
        func `anonymous mapping uses unchecked safety`() throws {
            let map = try Memory.Map(anonymousLength: 4096)

            let safety = map.safety

            map.unmap()

            #expect(safety == .unchecked)
        }
    #endif

    #if os(Windows)
        @Test
        func `anonymous mapping via static factory`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])

            let isMapped = map.isMapped
            let length = map.length

            map.unmap()

            #expect(isMapped)
            #expect(length == 4096)
        }

        @Test
        func `anonymous mapping read/write (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])

            try map.store(Byte(bitPattern: 42), at: 0)
            try map.store(Byte(bitPattern: 123), at: 100)

            let byte0 = try map[0]
            let byte100 = try map[100]

            map.unmap()

            #expect(byte0 == Byte(bitPattern: 42))
            #expect(byte100 == Byte(bitPattern: 123))
        }

        @Test
        func `withUnsafeBytes read access (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])

            try map.store(Byte(bitPattern: 1), at: 0)
            try map.store(Byte(bitPattern: 2), at: 1)
            try map.store(Byte(bitPattern: 3), at: 2)

            let sum = unsafe map.withUnsafeBytes { buffer -> Int in
                unsafe Int(buffer[0]) + Int(buffer[1]) + Int(buffer[2])
            }

            map.unmap()

            #expect(sum == 6)
        }

        @Test
        func `withUnsafeMutableBytes write access (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])

            unsafe map.withUnsafeMutableBytes { buffer in
                unsafe buffer[0] = 10
                unsafe buffer[1] = 20
                unsafe buffer[2] = 30
            }

            let byte0 = try map[0]
            let byte1 = try map[1]
            let byte2 = try map[2]

            map.unmap()

            #expect(byte0 == Byte(bitPattern: 10))
            #expect(byte1 == Byte(bitPattern: 20))
            #expect(byte2 == Byte(bitPattern: 30))
        }

        @Test
        func `debug description (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096)

            let description = map.debugDescription

            map.unmap()

            #expect(description.contains("mapped"))
            #expect(description.contains("4096"))
        }
    #endif

    #if os(macOS) || os(Linux)
        @Test
        func `withUnsafeBytes provides read access`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            try map.store(Byte(bitPattern: 1), at: 0)
            try map.store(Byte(bitPattern: 2), at: 1)
            try map.store(Byte(bitPattern: 3), at: 2)

            let sum = unsafe map.withUnsafeBytes { buffer -> Int in
                unsafe Int(buffer[0]) + Int(buffer[1]) + Int(buffer[2])
            }

            map.unmap()

            #expect(sum == 6)
        }

        @Test
        func `withUnsafeMutableBytes provides write access`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            unsafe map.withUnsafeMutableBytes { buffer in
                unsafe buffer[0] = 10
                unsafe buffer[1] = 20
                unsafe buffer[2] = 30
            }

            let byte0 = try map[0]
            let byte1 = try map[1]
            let byte2 = try map[2]

            map.unmap()

            #expect(byte0 == Byte(bitPattern: 10))
            #expect(byte1 == Byte(bitPattern: 20))
            #expect(byte2 == Byte(bitPattern: 30))
        }
    #endif

    #if os(macOS) || os(Linux)
        @Test(.timeLimit(.minutes(1)))
        func `file-backed mapping reads content`() throws {
            let content = "Hello, Memory Map!"
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .whole,
                access: .read,
                sharing: .shared,
                safety: .unchecked
            )

            let isMapped = map.isMapped
            let length = map.length

            let bytes = unsafe map.withUnsafeBytes { buffer -> [UInt8] in
                unsafe Array(buffer)
            }
            let readContent = Swift.String(decoding: bytes, as: UTF8.self)

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(isMapped)
            #expect(length == Memory.Address.Count(UInt(content.utf8.count)))
            #expect(readContent == content)
        }

        @Test(.timeLimit(.minutes(1)))
        func `file-backed mapping with read/write modifies file`() throws {
            let content = "0123456789"
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .whole,
                access: [.read, .write],
                sharing: .shared,
                safety: .unchecked
            )

            try map.store(Byte(bitPattern: 65), at: 0)
            try map.sync()

            let byte0 = try map[0]

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(byte0 == Byte(bitPattern: 65))
        }

        @Test(.timeLimit(.minutes(1)))
        func `copy-on-write does not modify original`() throws {
            let content = "Original"
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .whole,
                access: [.read, .write],
                sharing: .private,
                safety: .unchecked
            )

            let originalByte = try map[0]
            try map.store(Byte(bitPattern: 99), at: 0)

            let newByte = try map[0]

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(newByte == Byte(bitPattern: 99))
            #expect(originalByte == Byte(UInt8(ascii: "O")))
        }

        @Test(.timeLimit(.minutes(1)))
        func `static factory open() works`() throws {
            let content = "Factory test"
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map.open(
                fileDescriptor: tempFile.descriptor,
                range: .whole,
                access: .read
            )

            let isMapped = map.isMapped

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(isMapped)
        }

        @Test
        func `static factory anonymous() works`() throws {
            let map = try Memory.Map.anonymous(length: 4096)

            let isMapped = map.isMapped
            let length = map.length

            map.unmap()

            #expect(isMapped)
            #expect(length == 4096)
        }

        @Test(.timeLimit(.minutes(1)))
        func `bytes range with offset and length`() throws {
            let content = Swift.String(repeating: "X", count: 8192)
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .bytes(offset: 4096, length: 1024),
                access: .read,
                safety: .unchecked
            )

            let length = map.length

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(length == 1024)
        }
    #endif

    #if os(Linux)
        @Test(.timeLimit(.minutes(1)))
        func `mmap offset mapping for io_uring-style APIs`() throws {

            let content = Swift.String(repeating: "X", count: 8192)
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                mmapOffset: Kernel.File.Offset(4096),
                length: 4096,
                access: .read,
                sharing: .shared
            )

            let isMapped = map.isMapped
            let length = map.length

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(isMapped)
            #expect(length == 4096)
        }
    #endif

    #if os(macOS) || os(Linux)
        @Test
        func `sync on anonymous mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            try map.store(Byte(bitPattern: 42), at: 0)

            do throws(Memory.Error) {
                try map.sync()
            } catch {

            }

            map.unmap()
        }

        @Test(.timeLimit(.minutes(1)))
        func `sync async flag`() throws {
            let content = "Sync test"
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .whole,
                access: [.read, .write],
                sharing: .shared,
                safety: .unchecked
            )

            try map.store(Byte(bitPattern: 65), at: 0)

            try map.sync(completion: .awaited)
            try map.sync(completion: .scheduled)

            map.unmap()
            Kernel.File.Test.delete(tempFile)
        }
    #endif

    #if os(macOS) || os(Linux)
        @Test
        func `protect changes access`() throws {
            var map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            try map.store(Byte(bitPattern: 42), at: 0)
            try map.protect(.read)

            let access = map.access
            let byte0 = try map[0]

            map.unmap()

            #expect(access == .read)
            #expect(!access.allows.write)
            #expect(byte0 == Byte(bitPattern: 42))
        }

        @Test
        func `protect restores write access`() throws {
            var map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])

            try map.protect(.read)
            try map.protect([.read, .write])

            let access = map.access
            try map.store(Byte(bitPattern: 100), at: 0)
            let byte0 = try map[0]

            map.unmap()

            #expect(access.allows.write)
            #expect(byte0 == Byte(bitPattern: 100))
        }
    #endif

    #if os(macOS) || os(Linux)
        @Test(.timeLimit(.minutes(1)))
        func `remap to new range`() throws {

            let firstHalf = Swift.String(repeating: "A", count: 4096)
            let secondHalf = Swift.String(repeating: "B", count: 4096)
            let content = firstHalf + secondHalf
            let tempFile = try Kernel.File.Test.temporary(content: content)

            var map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .bytes(offset: 0, length: 4096),
                access: .read,
                safety: .unchecked
            )

            let firstByte = try map[0]

            map = try map.remap(
                fileDescriptor: tempFile.descriptor,
                range: .bytes(offset: 4096, length: 4096)
            )

            let secondByte = try map[0]

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(firstByte == Byte(UInt8(ascii: "A")))
            #expect(secondByte == Byte(UInt8(ascii: "B")))
        }
    #endif

    #if os(macOS) || os(Linux)
        @Test
        func `debug description`() throws {
            let map = try Memory.Map(anonymousLength: 4096)

            let description = map.debugDescription

            map.unmap()

            #expect(description.contains("mapped"))
            #expect(description.contains("4096"))
        }
    #endif
}

extension Memory.Map.Test.`Edge Case` {
    #if os(macOS) || os(Linux)
        @Test(.timeLimit(.minutes(1)))
        func `empty file throws size error`() throws {
            let tempFile = try Kernel.File.Test.temporary()

            #expect(throws: Memory.Error.self) {
                _ = try Memory.Map(
                    fileDescriptor: tempFile.descriptor,
                    range: .whole,
                    access: .read,
                    safety: .unchecked
                )
            }

            Kernel.File.Test.delete(tempFile)
        }

        @Test
        func `write-only access throws`() throws {
            #expect(throws: Memory.Error.self) {
                _ = try Memory.Map(anonymousLength: 4096, access: .write)
            }
        }

        @Test
        func `unmap consumes mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096)
            let wasMapped = map.isMapped

            map.unmap()

            #expect(wasMapped)
        }

        @Test(.timeLimit(.minutes(1)))
        func `zero-length bytes range behavior`() throws {

            let content = "Test content"
            let tempFile = try Kernel.File.Test.temporary(content: content)

            #expect(throws: Memory.Error.self) {
                _ = try Memory.Map(
                    fileDescriptor: tempFile.descriptor,
                    range: .bytes(offset: 0, length: 0),
                    access: .read,
                    safety: .unchecked
                )
            }

            Kernel.File.Test.delete(tempFile)
        }

        @Test
        func `non-page-aligned length is rounded up`() throws {
            let map = try Memory.Map(anonymousLength: 100, access: [.read, .write])

            let length = map.length
            let hasBase = unsafe map.baseAddress != nil

            map.unmap()

            #expect(length == 100)
            #expect(hasBase)
        }

        @Test(.timeLimit(.minutes(1)))
        func `offset at allocation granularity boundary`() throws {

            let content = Swift.String(repeating: "X", count: 131072)
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let offsetBytes: Int = try Memory.Allocation.granularity.underlying.magnitude()
            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .bytes(offset: Kernel.File.Offset(Int64(offsetBytes)), length: 4096),
                access: .read,
                safety: .unchecked
            )

            let isMapped = map.isMapped
            let length = map.length

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(isMapped)
            #expect(length == 4096)
        }

        @Test(.timeLimit(.minutes(1)))
        func `non-granularity-aligned offset works`() throws {

            let content = Swift.String(repeating: "Y", count: 131072)
            let tempFile = try Kernel.File.Test.temporary(content: content)

            let map = try Memory.Map(
                fileDescriptor: tempFile.descriptor,
                range: .bytes(offset: 1000, length: 4096),
                access: .read,
                safety: .unchecked
            )

            let isMapped = map.isMapped
            let length = map.length

            let byte0 = try map[0]

            map.unmap()
            Kernel.File.Test.delete(tempFile)

            #expect(isMapped)
            #expect(length == 4096)
            #expect(byte0 == Byte(UInt8(ascii: "Y")))
        }

        @Test
        func `subscript at last valid index`() throws {
            let map = try Memory.Map(anonymousLength: 100, access: [.read, .write])

            try map.store(Byte(bitPattern: 255), at: 99)
            let byte = try map[99]

            map.unmap()

            #expect(byte == Byte(bitPattern: 255))
        }

        @Test
        func `subscript at first index`() throws {
            let map = try Memory.Map(anonymousLength: 100, access: [.read, .write])

            try map.store(Byte(bitPattern: 1), at: 0)
            let byte = try map[0]

            map.unmap()

            #expect(byte == Byte(bitPattern: 1))
        }
    #endif

    #if os(Windows)
        @Test
        func `write-only access throws (Windows)`() throws {
            #expect(throws: Memory.Error.self) {
                _ = try Memory.Map.anonymous(length: 4096, access: .write)
            }
        }

        @Test
        func `unmap consumes mapping (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 4096)
            let wasMapped = map.isMapped

            map.unmap()

            #expect(wasMapped)
        }

        @Test
        func `non-page-aligned length is rounded up (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 100, access: [.read, .write])

            let length = map.length
            let hasBase = unsafe map.baseAddress != nil

            map.unmap()

            #expect(length == 100)
            #expect(hasBase)
        }

        @Test
        func `subscript at last valid index (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 100, access: [.read, .write])

            try map.store(Byte(bitPattern: 255), at: 99)
            let byte = try map[99]

            map.unmap()

            #expect(byte == Byte(bitPattern: 255))
        }

        @Test
        func `subscript at first index (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 100, access: [.read, .write])

            try map.store(Byte(bitPattern: 1), at: 0)
            let byte = try map[0]

            map.unmap()

            #expect(byte == Byte(bitPattern: 1))
        }
    #endif
}

extension Memory.Map.Test.`Edge Case` {

    static let refused: Memory.Error = .map(.invalid(.length))

    @Test
    func `an index past the end reads and stores nothing`() throws {
        let map = try Memory.Map.anonymous(length: 100)
        for index in [100, Memory.Map.Index(Ordinal(UInt.max))] as [Memory.Map.Index] {
            #expect(throws: Memory.Error.map(.invalid(.offset))) { _ = try map[index] }
            #expect(throws: Memory.Error.map(.invalid(.offset))) { try map.store(Byte(bitPattern: 1), at: index) }
        }
        map.unmap()
    }

    @Test
    func `a mapping that is only read stores nothing`() throws {
        let map = try Memory.Map.anonymous(length: 100, access: .read)
        #expect(throws: Memory.Error.access) { try map.store(Byte(bitPattern: 1), at: 0) }
        #expect(try map[0] == Byte(bitPattern: 0))
        map.unmap()
    }

    @Test
    func `a map without a region has no bytes`() {
        for region in [nil, Memory.Map.Region(base: Memory.Address(_unchecked: Ordinal(0)), length: 8)] {
            let map = Memory.Map(
                region: region,
                offset: 0,
                length: 8,
                access: [.read, .write],
                sharing: .private,
                safety: .unchecked,
                lockToken: nil,
                unmap: { _ in }
            )
            #expect(throws: Memory.Error.unmapped) { _ = try map[0] }
            #expect(throws: Memory.Error.unmapped) { try map.store(Byte(bitPattern: 1), at: 0) }
            #expect(unsafe map.withUnsafeBytes { $0.count } == 0)
            #expect(unsafe map.withUnsafeMutableBytes { $0.count } == 0)
            let bare = unsafe map.baseAddress == nil
            #expect(bare)
        }
    }

    @Test
    func `a map whose length no buffer can have hands out no bytes`() throws {
        let region = try Memory.Map.Anonymous.map(length: 4096)
        let map = Memory.Map(
            region: region,
            offset: 0,
            length: Memory.Address.Count(UInt.max),
            access: [.read, .write],
            sharing: .private,
            safety: .unchecked,
            lockToken: nil,
            unmap: { region in
                #if os(Windows)
                    do { try Memory.Map.Anonymous.unmap(addr: region.base, length: region.length) } catch {}
                #else
                    do { try Memory.Map.unmap(region) } catch {}
                #endif
            }
        )
        #expect(unsafe map.withUnsafeBytes { $0.count } == 0)
        #expect(unsafe map.withUnsafeMutableBytes { $0.count } == 0)
    }

    @Test(arguments: [0, -1, Int64.min, Int64.max] as [Int64])
    func `a length no mapping can have is refused`(_ length: Int64) {
        #expect(throws: Self.refused) { _ = try Memory.Map.anonymous(length: Kernel.File.Size(length)) }
    }

    @Test
    func `an extent holds the bytes before the start, the length and whole pages`() throws {
        let page: Int64 = try Memory.Map.Page.alignment.magnitude()
        let whole = try Memory.Map.extent(length: Kernel.File.Size(page))
        #expect(whole.offset == 0)
        #expect(whole.length == Memory.Address.Count(UInt(page)))
        #expect(whole.region == Memory.Address.Count(UInt(page)))
        let shifted = try Memory.Map.extent(length: Kernel.File.Size(page), after: 1)
        #expect(shifted.offset == 1)
        #expect(shifted.length == Memory.Address.Count(UInt(page)))
        #expect(shifted.region == Memory.Address.Count(UInt(2 * page)))
        #expect(shifted.pages == Kernel.File.Size(2 * page))
        let largest = Int64.max - (page - 1)
        #expect(try Memory.Map.extent(length: Kernel.File.Size(largest)).pages == Kernel.File.Size(largest))
        #expect(throws: Self.refused) { _ = try Memory.Map.extent(length: Kernel.File.Size(largest + 1)) }
        #expect(throws: Self.refused) { _ = try Memory.Map.extent(length: Kernel.File.Size(Int64.max), after: 1) }
    }

    #if os(macOS) || os(Linux)
        @Test(.timeLimit(.minutes(1)), arguments: [0, -1, Int64.max] as [Int64])
        func `a range of a file with a length no mapping can have is refused`(_ length: Int64) throws {
            let file = try Kernel.File.Test.temporary(content: "content")
            #expect(throws: Self.refused) {
                _ = try Memory.Map(
                    fileDescriptor: file.descriptor,
                    range: .bytes(offset: 1000, length: Kernel.File.Size(length)),
                    safety: .unchecked
                )
            }
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a start inside a page reads the byte at that start`() throws {
            let content = Swift.String(repeating: "a", count: 1000) + "b" + Swift.String(repeating: "c", count: 9000)
            let file = try Kernel.File.Test.temporary(content: content)
            let map = try Memory.Map(
                fileDescriptor: file.descriptor,
                range: .bytes(offset: 1000, length: 2),
                safety: .unchecked
            )
            #expect(try map[0] == Byte(UInt8(ascii: "b")))
            #expect(try map[1] == Byte(UInt8(ascii: "c")))
            #expect(throws: Memory.Error.map(.invalid(.offset))) { _ = try map[2] }
            map.unmap()
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a mapping that is only read has no writable bytes to hand out`() async {
            await #expect(processExitsWith: .failure) {
                let map = try Memory.Map.anonymous(length: 100, access: .read)
                unsafe map.withUnsafeMutableBytes { _ in }
            }
        }
    #endif
}

extension Memory.Map.Test.Performance {
    #if os(macOS) || os(Linux)
        @Test
        func `Map/unmap cycle`() throws {
            for _ in 0..<10 {
                let map = try Memory.Map(anonymousLength: 4096)
                map.unmap()
            }
        }

        @Test
        func `Sequential write throughput`() throws {
            let map = try Memory.Map(anonymousLength: 65536, access: [.read, .write])

            unsafe map.withUnsafeMutableBytes { buffer in
                for i in (0..<buffer.count) {
                    unsafe buffer[i] = UInt8(truncatingIfNeeded: i)
                }
            }

            map.unmap()
        }
    #endif

    #if os(Windows)
        @Test
        func `Map/unmap cycle (Windows)`() throws {
            for _ in 0..<10 {
                let map = try Memory.Map.anonymous(length: 4096)
                map.unmap()
            }
        }

        @Test
        func `Sequential write throughput (Windows)`() throws {
            let map = try Memory.Map.anonymous(length: 65536, access: [.read, .write])

            unsafe map.withUnsafeMutableBytes { buffer in
                for i in (0..<buffer.count) {
                    unsafe buffer[i] = UInt8(truncatingIfNeeded: i)
                }
            }

            map.unmap()
        }
    #endif
}

extension Memory.Map.Test.Integration {
    #if os(Windows)
        @Test(.timeLimit(.minutes(1)))
        func `coordinated file mapping holds its exclusive lock until unmap (Windows)`() throws {
            let path = try Path(validating: Kernel.Temporary.path(prefix: "memory-map-lock"))
            let owner = try Kernel.File.Open.open(
                path: path.view,
                mode: .readWrite,
                permissions: .standard,
                options: [.create, .truncate]
            )
            let other = try Kernel.File.Open.open(
                path: path.view,
                mode: .readWrite,
                permissions: .standard,
                options: []
            )
            defer { try? Kernel.File.Delete.delete(path.view) }

            let content = Array(repeating: UInt8(7), count: 4096)
            _ = try content.withUnsafeBytes { buffer in
                try unsafe Kernel.IO.Write.write(owner, from: buffer)
            }

            let map = try Memory.Map.open(
                fileHandle: owner,
                range: .whole,
                access: [.read, .write],
                sharing: .shared,
                safety: .coordinated(.exclusive, scope: .file)
            )

            #expect(throws: Kernel.Lock.Error.self) {
                try Kernel.Lock.Immediate.lock(other, range: .file, kind: .exclusive)
            }

            map.unmap()

            try Kernel.Lock.Immediate.lock(other, range: .file, kind: .exclusive)
            try Kernel.Lock.unlock(other, range: .file)
        }
    #endif
}

#if os(macOS) || os(Linux)

    extension Memory.Map.Test {

        static func locked(_ path: Swift.String) throws -> Bool {
            try Path.scope(path) { path in
                let descriptor = try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: 0, options: [])
                do throws(Kernel.Lock.Error) {
                    try Kernel.Lock.Immediate.lock(descriptor, range: .bytes(start: 0, end: 1), kind: .exclusive)
                    return false
                } catch {
                    return true
                }
            }
        }
    }

    extension Memory.Map.Test.`Edge Case` {

        static func map(_ region: Memory.Map.Region?) -> Memory.Map {
            Memory.Map(
                region: region,
                offset: 0,
                length: 8,
                access: [.read, .write],
                sharing: .private,
                safety: .unchecked,
                lockToken: nil,
                unmap: Memory.Map.release(_:)
            )
        }

        @Test
        func `a map without a region is unmapped in every call`() {
            var map = Self.map(nil)
            #expect(throws: Memory.Error.unmapped) { try map.protect(.read) }
            #expect(throws: Memory.Error.unmapped) { try map.sync() }
            map.advise(.normal)
            let description = map.debugDescription
            #expect(description.contains("unmapped"))
            let mapped = map.isMapped
            #expect(!mapped)
            map.unmap()
        }

        @Test
        func `a region no mapping holds cannot be protected, synced or unmapped`() {
            let region = Memory.Map.Region(base: Memory.Address(_unchecked: Ordinal(UInt(1) << 62 + 1)), length: 4096)
            var map = Self.map(region)
            #expect(throws: Memory.Error.self) { try map.protect(.read) }
            let access = map.access
            #expect(access == [.read, .write])
            #expect(throws: Memory.Error.self) { try map.sync() }
            map.unmap()
        }

        @Test
        func `a mapping the system refuses is reported`() throws {
            let huge = Kernel.File.Size(Int64(1) << 60)
            #expect(throws: Memory.Error.map(.map(.ENOMEM))) { _ = try Memory.Map.anonymous(length: huge) }
            #expect(throws: Memory.Error.self) {
                _ = try Memory.Map(fileDescriptor: .invalid, range: .bytes(offset: 0, length: 8), safety: .unchecked)
            }
            #expect(throws: Memory.Error.self) {
                _ = try Memory.Map(fileDescriptor: .invalid, range: .whole, safety: .unchecked)
            }
            #if os(Linux)
                #expect(throws: Memory.Error.self) {
                    _ = try Memory.Map(fileDescriptor: .invalid, mmapOffset: 0, length: 8)
                }
            #endif
        }

        @Test(.timeLimit(.minutes(1)), arguments: [Memory.Map.Safety.coordinated(.exclusive, scope: .file), nil])
        func `a coordinated mapping locks the file for other processes until it is unmapped`(
            _ safety: Memory.Map.Safety?
        ) async throws {
            let file = try Kernel.File.Test.temporary(content: "lock")
            let path = file.path
            let map = try Memory.Map(
                fileDescriptor: file.descriptor,
                range: .whole,
                access: [.read, .write],
                safety: safety
            )
            let held = map.safety
            #expect(held == safety ?? .coordinated(.exclusive, scope: .mapped))
            await #expect(processExitsWith: .success) { [path = path as Swift.String] in
                try #require(try Memory.Map.Test.locked(path))
            }
            map.unmap()
            await #expect(processExitsWith: .success) { [path = path as Swift.String] in
                try #require(try !Memory.Map.Test.locked(path))
            }
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a mapping moved to another range still locks the file`() async throws {
            let file = try Kernel.File.Test.temporary(content: "lock")
            let path = file.path
            let map = try Memory.Map(
                fileDescriptor: file.descriptor,
                range: .whole,
                access: [.read, .write],
                safety: .coordinated(.exclusive, scope: .file)
            )
            let moved = try map.remap(fileDescriptor: file.descriptor, range: .bytes(offset: 1, length: 2))
            #expect(try moved[0] == Byte(UInt8(ascii: "o")))
            await #expect(processExitsWith: .success) { [path = path as Swift.String] in
                try #require(try Memory.Map.Test.locked(path))
            }
            moved.unmap()
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `writing without reading is refused for every mapping of a file`() throws {
            let file = try Kernel.File.Test.temporary(content: "access")
            #expect(throws: Memory.Error.access) {
                _ = try Memory.Map(fileDescriptor: file.descriptor, range: .whole, access: .write, safety: .unchecked)
            }
            #if os(Linux)
                #expect(throws: Memory.Error.access) {
                    _ = try Memory.Map(fileDescriptor: file.descriptor, mmapOffset: 0, length: 6, access: .write)
                }
            #endif
            var map = try Memory.Map.anonymous(length: 6)
            #expect(throws: Memory.Error.access) { try map.protect(.write) }
            map.unmap()
            Kernel.File.Test.delete(file)
        }

        #if os(Linux)
            static func isMapped(_ path: Swift.String) throws -> Bool {
                try Swift.String(contentsOfFile: "/proc/self/maps", encoding: .utf8).contains(path)
            }

            @Test(.timeLimit(.minutes(1)))
            func `a mapping leaves the process when it is unmapped or its lock is refused`() throws {
                let file = try Kernel.File.Test.temporary(content: "maps")
                let map = try Memory.Map(fileDescriptor: file.descriptor, range: .whole, safety: .unchecked)
                let during = try Self.isMapped(file.path)
                map.unmap()
                #expect(during)
                #expect(try !Self.isMapped(file.path))
                try Path.scope(file.path) { path in
                    let reader = try Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
                    #expect(throws: Memory.Error.self) {
                        _ = try Memory.Map(fileDescriptor: reader, range: .whole, safety: .coordinated(.exclusive, scope: .file))
                    }
                }
                #expect(try !Self.isMapped(file.path))
                Kernel.File.Test.delete(file)
            }
        #endif

        @Test(.timeLimit(.minutes(1)))
        func `a file that is only read takes no exclusive lock and stays unmapped`() throws {
            let file = try Kernel.File.Test.temporary(content: "lock")
            try Path.scope(file.path) { path in
                let reader = try Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
                #expect(throws: Memory.Error.self) {
                    _ = try Memory.Map(
                        fileDescriptor: reader,
                        range: .whole,
                        safety: .coordinated(.exclusive, scope: .file)
                    )
                }
            }
            Kernel.File.Test.delete(file)
        }

        @Test
        func `a descriptor that is closed gives no lock and a lock on it ends quietly`() {
            #expect(throws: Kernel.Lock.Error.unavailable) {
                _ = try Memory.Lock.Token.acquire(descriptor: .invalid, range: .file, kind: .shared)
            }
            Memory.Lock.Token.unlock(.invalid, range: .file)
        }

        @Test
        func `advice reaches the kernel under its own name`() throws {
            let map = try Memory.Map.anonymous(length: 4096)
            try map.store(Byte(bitPattern: 7), at: 0)
            Memory.Map.Advice.normal(map)
            Memory.Map.Advice.sequential(map)
            Memory.Map.Advice.random(map)
            Memory.Map.Advice.prefetch(map)
            #expect(try map[0] == Byte(bitPattern: 7))
            #if os(Linux)
                Memory.Map.Advice.forget(map)
                #expect(try map[0] == Byte(bitPattern: 0))
            #endif
            map.unmap()
        }
    }

#endif
