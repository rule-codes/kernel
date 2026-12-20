#if !os(Windows)
    internal import Error
    public import Path

    extension POSIX.Kernel.File {

        public enum Copy {}
    }

    extension POSIX.Kernel.File.Copy {

        public static func copy(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed,
            options: Options = .init()
        ) throws(POSIX.Kernel.File.Copy.Error) {

            let sourceStats = try getSourceStats(source, followSymlinks: options.followSymlinks)

            if sourceStats.type == .directory {
                throw .isDirectory
            }

            let sourceIsSymlink: Bool
            sourceIsSymlink =
                if case .link(.symbolic) = sourceStats.type {
                    true
                } else {
                    false
                }

            try handleDestination(destination, overwrite: options.overwrite)

            if !options.followSymlinks && sourceIsSymlink {
                try copySymlink(from: source, to: destination)
                return
            }

            try cloneFile(from: source, to: destination)

            if options.attributes {
                try copyAttributes(
                    to: destination,
                    permissions: sourceStats.permissions,
                    accessTime: sourceStats.accessTime,
                    modificationTime: sourceStats.modificationTime
                )
            }
        }
    }

    extension POSIX.Kernel.File.Copy {
        private static func getSourceStats(
            _ source: borrowing Path.Borrowed,
            followSymlinks: Bool
        ) throws(POSIX.Kernel.File.Copy.Error) -> POSIX.Kernel.File.Stats {
            do throws(POSIX.Kernel.File.Stats.Error) {
                if followSymlinks {
                    return try POSIX.Kernel.File.Stats.get(path: source)
                }
                return try POSIX.Kernel.File.Stats.lget(path: source)
            } catch let error {

                if case .platform(let platformError) = error,
                    platformError.code == .ENOENT
                {
                    throw .sourceNotFound
                }

                throw .operation("stat failed: \(error)")
            }
        }
    }

    extension POSIX.Kernel.File.Copy {
        private static func handleDestination(
            _ destination: borrowing Path.Borrowed,
            overwrite: Bool
        ) throws(POSIX.Kernel.File.Copy.Error) {

            guard overwrite else {
                return
            }

            let destStats: POSIX.Kernel.File.Stats?
            do throws(POSIX.Kernel.File.Stats.Error) {
                destStats = try POSIX.Kernel.File.Stats.lget(path: destination)
            } catch {

                destStats = nil
            }

            guard let stats = destStats else {
                return
            }

            if stats.type == .directory {
                throw .isDirectory
            }

            do throws(POSIX.Kernel.File.Delete.Error) {
                try POSIX.Kernel.File.Delete.delete(destination)
            } catch let error {
                throw .unlink(error)
            }
        }
    }

    extension POSIX.Kernel.File.Copy {
        private static func cloneFile(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Copy.Error) {
            do throws(POSIX.Kernel.File.Clone.Error) {
                _ = try POSIX.Kernel.File.Clone.clone(
                    from: source,
                    to: destination,
                    behavior: .reflinkOrCopy
                )
            } catch let error {
                switch error {
                case .sourceNotFound:
                    throw .sourceNotFound

                case .destinationExists:
                    throw .destinationExists

                case .permissionDenied:
                    throw .permissionDenied

                case .isDirectory:
                    throw .isDirectory

                default:

                    throw .operation("clone failed: \(error)")
                }
            }
        }
    }

    extension POSIX.Kernel.File.Copy {
        private static func copySymlink(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Copy.Error) {

            let target: Swift.String
            do throws(POSIX.Kernel.Link.Symbolic.Error) {
                let kernelTarget = try POSIX.Kernel.Link.Symbolic.target(at: source)
                target = Swift.String(kernelTarget)
            } catch let error {

                throw .operation("readlink failed: \(error)")
            }

            do throws(Path.String.Error<POSIX.Kernel.Link.Symbolic.Error>) {
                try Path.scope(target) { targetView throws(POSIX.Kernel.Link.Symbolic.Error) in
                    try POSIX.Kernel.Link.Symbolic.create(target: targetView, at: destination)
                }
            } catch {
                if case .body(.exists) = error {
                    throw .destinationExists
                }
                throw .operation("symlink create failed: \(error)")
            }
        }
    }

    extension POSIX.Kernel.File.Copy {
        private static func copyAttributes(
            to destination: borrowing Path.Borrowed,
            permissions: POSIX.Kernel.File.Permissions,
            accessTime: Time.Instant,
            modificationTime: Time.Instant
        ) throws(POSIX.Kernel.File.Copy.Error) {

            do throws(POSIX.Kernel.File.Attributes.Error) {
                try POSIX.Kernel.File.Attributes.set(permissions, at: destination)
            } catch {
                throw .attributes(error)
            }

            do throws(POSIX.Kernel.File.Times.Error) {
                try POSIX.Kernel.File.Times.set(
                    access: accessTime,
                    modification: modificationTime,
                    at: destination
                )
            } catch {
                throw .times(error)
            }
        }
    }
#endif
