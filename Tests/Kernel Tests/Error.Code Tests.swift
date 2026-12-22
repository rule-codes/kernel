import Error
import Testing

@testable import Kernel

@Suite struct `Error.Code Tests` {
    @Test func `each named code is the platform's code for that failure`() {
        let codes: [Error::Error.Code] = [.io, .notFound, .invalid, .accessDenied, .exists, .notSupported]
        #if os(Windows)
            let expected: [Error::Error.Code] = [
                .ERROR_IO_DEVICE, .ERROR_FILE_NOT_FOUND, .ERROR_INVALID_PARAMETER,
                .ERROR_ACCESS_DENIED, .ERROR_FILE_EXISTS, .ERROR_NOT_SUPPORTED,
            ]
        #else
            let expected: [Error::Error.Code] = [.EIO, .ENOENT, .EINVAL, .EACCES, .EEXIST, .ENOTSUP]
        #endif
        #expect(codes == expected)
    }
}
