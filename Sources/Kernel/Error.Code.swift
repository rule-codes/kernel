public import Error

extension Error::Error.Code {

    public static var io: Self {
        #if os(Windows)
            .ERROR_IO_DEVICE
        #else
            .EIO
        #endif
    }

    public static var notFound: Self {
        #if os(Windows)
            .ERROR_FILE_NOT_FOUND
        #else
            .ENOENT
        #endif
    }

    public static var invalid: Self {
        #if os(Windows)
            .ERROR_INVALID_PARAMETER
        #else
            .EINVAL
        #endif
    }

    public static var accessDenied: Self {
        #if os(Windows)
            .ERROR_ACCESS_DENIED
        #else
            .EACCES
        #endif
    }

    public static var exists: Self {
        #if os(Windows)
            .ERROR_FILE_EXISTS
        #else
            .EEXIST
        #endif
    }

    public static var notSupported: Self {
        #if os(Windows)
            .ERROR_NOT_SUPPORTED
        #else
            .ENOTSUP
        #endif
    }
}
