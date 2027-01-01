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

            if case .fifo = sourceStats.type { throw .specialFile }
            if case .socket = sourceStats.type { throw .specialFile }

            if options.overwrite, identities(of: source).contains(where: identities(of: destination).contains) {
                throw .sameItem
            }

            try handleDestination(destination, overwrite: options.overwrite)

            if !options.followSymlinks && sourceIsSymlink {
                try copySymlink(from: source, to: destination)
                return
            }

            try cloneFile(from: source, to: destination, attributes: options.attributes)

            if options.attributes {
                try copyPermissions(sourceStats.permissions, to: destination)
                try copyTimes(access: sourceStats.accessTime, modification: sourceStats.modificationTime, to: destination)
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

        private static func identities(
            of path: borrowing Path.Borrowed
        ) -> [Identity] {
            var identities: [Identity] = []
            do throws(POSIX.Kernel.File.Stats.Error) {
                identities.append(Identity(try POSIX.Kernel.File.Stats.lget(path: path)))
                identities.append(Identity(try POSIX.Kernel.File.Stats.get(path: path)))
            } catch {
            }
            return identities
        }

        private struct Identity: Equatable {
            let device: POSIX.Kernel.Device
            let inode: POSIX.Kernel.Inode

            init(_ stats: POSIX.Kernel.File.Stats) {
                device = stats.device
                inode = stats.inode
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

            let stats: POSIX.Kernel.File.Stats
            do throws(POSIX.Kernel.File.Stats.Error) {
                stats = try POSIX.Kernel.File.Stats.lget(path: destination)
            } catch {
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
            to destination: borrowing Path.Borrowed,
            attributes: Bool
        ) throws(POSIX.Kernel.File.Copy.Error) {
            #if os(macOS)
                let behavior: POSIX.Kernel.File.Clone.Behavior = attributes ? .reflinkOrCopy : .copyOnly
            #else
                let behavior = POSIX.Kernel.File.Clone.Behavior.reflinkOrCopy
            #endif
            do throws(POSIX.Kernel.File.Clone.Error) {
                _ = try POSIX.Kernel.File.Clone.clone(
                    from: source,
                    to: destination,
                    behavior: behavior
                )
            } catch {
                throw Error(from: error)
            }
        }
    }

    extension POSIX.Kernel.File.Copy {
        static func copySymlink(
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
        static func copyPermissions(
            _ permissions: POSIX.Kernel.File.Permissions,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Copy.Error) {
            do throws(POSIX.Kernel.File.Attributes.Error) {
                try POSIX.Kernel.File.Attributes.set(permissions, at: destination)
            } catch {
                throw .attributes(error)
            }
        }

        static func copyTimes(
            access accessTime: Time.Instant,
            modification modificationTime: Time.Instant,
            to destination: borrowing Path.Borrowed
        ) throws(POSIX.Kernel.File.Copy.Error) {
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
