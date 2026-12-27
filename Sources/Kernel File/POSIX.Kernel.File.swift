#if !os(Windows)
    public import Path

    extension POSIX.Kernel.File {

        public static func open(
            _ path: borrowing Path.Borrowed,
            configuration: Open.Configuration = .init()
        ) throws(Open.Error) -> Handle {

            let requirements = Direct.Requirements(path)

            let resolved: Direct.Mode.Resolved
            do throws(POSIX.Kernel.File.Direct.Error) {
                resolved = try configuration.cache.resolve(given: requirements)
            } catch {
                throw .platform(Error::Error(code: .ENOTSUP))
            }

            let descriptor = try Open.open(
                path: path,
                mode: configuration.mode,
                permissions: .standard,
                options: configuration.options(for: resolved)
            )

            return Handle(
                descriptor: descriptor,
                mode: resolved,
                requirements: requirements
            )
        }
    }
#endif
