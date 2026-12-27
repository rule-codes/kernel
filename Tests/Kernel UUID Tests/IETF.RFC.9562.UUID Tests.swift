#if RFC9562
    import Testing

    @testable import Kernel_UUID

    extension IETF.RFC.`9562`.UUID {
        enum Test {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension IETF.RFC.`9562`.UUID.Test.Unit {
        @Test
        func `v4() returns a UUID with version 4 bits set`() throws {
            let uuid = try IETF.RFC.`9562`.UUID.v4()

            #expect((uuid.bytes.6 & 0xF0) == 0x40)
        }

        @Test
        func `v4() returns a UUID with RFC 4122 variant bits set`() throws {
            let uuid = try IETF.RFC.`9562`.UUID.v4()

            #expect((uuid.bytes.8 & 0xC0) == 0x80)
        }

        @Test
        func `v4() returns different UUIDs on successive calls`() throws {
            let first = try IETF.RFC.`9562`.UUID.v4()
            let second = try IETF.RFC.`9562`.UUID.v4()

            #expect(first != second)
        }
    }

    extension IETF.RFC.`9562`.UUID.Test.Unit {
        @Test
        func `v7(at:) encodes the timestamp in big-endian bytes 0-5`() throws {
            let timestamp: Int64 = 0x0123_4567_89AB
            let uuid = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: timestamp))
            #expect(uuid.bytes.0 == 0x01)
            #expect(uuid.bytes.1 == 0x23)
            #expect(uuid.bytes.2 == 0x45)
            #expect(uuid.bytes.3 == 0x67)
            #expect(uuid.bytes.4 == 0x89)
            #expect(uuid.bytes.5 == 0xAB)
        }

        @Test
        func `v7(at:) returns different UUIDs for one time`() throws {
            let timestamp = try IETF.RFC.`9562`.Timestamp(unixMilliseconds: 0)
            let first = try IETF.RFC.`9562`.UUID.v7(at: timestamp)
            let second = try IETF.RFC.`9562`.UUID.v7(at: timestamp)
            #expect(first != second)
        }

        @Test
        func `v7(at:) sets version 7 bits`() throws {
            let uuid = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: 0))

            #expect((uuid.bytes.6 & 0xF0) == 0x70)
        }

        @Test
        func `v7(at:) sets RFC 4122 variant bits`() throws {
            let uuid = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: 0))
            #expect((uuid.bytes.8 & 0xC0) == 0x80)
        }

        @Test
        func `v7(at:) is monotone in the timestamp`() throws {

            let earlier = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: 1_000_000_000_000))
            let later = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: 1_000_000_000_001))

            let earlierPrefix: [UInt8] = [
                earlier.bytes.0, earlier.bytes.1, earlier.bytes.2,
                earlier.bytes.3, earlier.bytes.4, earlier.bytes.5,
            ]
            let laterPrefix: [UInt8] = [
                later.bytes.0, later.bytes.1, later.bytes.2,
                later.bytes.3, later.bytes.4, later.bytes.5,
            ]
            #expect(earlierPrefix.lexicographicallyPrecedes(laterPrefix))
        }
    }

    extension IETF.RFC.`9562`.UUID.Test.`Edge Case` {
        @Test
        func `v7(at:) accepts the 48-bit maximum`() throws {
            let max48: Int64 = 0xFFFF_FFFF_FFFF
            let uuid = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: max48))
            #expect(uuid.bytes.0 == 0xFF)
            #expect(uuid.bytes.5 == 0xFF)
        }

        @Test
        func `v4() and v7() produce distinguishable versions`() throws {
            let four = try IETF.RFC.`9562`.UUID.v4()
            let seven = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: 0))
            #expect((four.bytes.6 & 0xF0) != (seven.bytes.6 & 0xF0))
        }

        @Test
        func `a timestamp outside 48 bits is refused before v7(at:) can trap`() {
            #expect(throws: IETF.RFC.`9562`.Timestamp.Error.outOfRange) {
                try IETF.RFC.`9562`.Timestamp(unixMilliseconds: -1)
            }
            #expect(throws: IETF.RFC.`9562`.Timestamp.Error.outOfRange) {
                try IETF.RFC.`9562`.Timestamp(unixMilliseconds: 0x1_0000_0000_0000)
            }
        }
    }
#endif
