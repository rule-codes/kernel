#if RFC9562
    import Testing

    @testable import Kernel_UUID

    extension IETF.RFC.`4122`.UUID.Test.`Edge Case` {
        @Test
        func `v7(at:) accepts the epoch`() throws {
            let uuid = try IETF.RFC.`9562`.UUID.v7(at: IETF.RFC.`9562`.Timestamp(unixMilliseconds: 0))
            #expect(uuid.bytes.0 == 0)
            #expect(uuid.bytes.5 == 0)
            #expect(uuid.bytes.6 >> 4 == 7)
        }
    }
#endif
