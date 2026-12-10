#if os(Windows)

    extension Windows.Kernel.File.Copy {

        public typealias Error = Microsoft.Windows.`32`.Kernel.File.Copy.Error
    }

    extension Windows.Kernel.File.Copy {

        public static func copy(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed,
            options: Options = .init()
        ) throws(Windows.Kernel.File.Copy.Error) {

            let sourceStats = try getSourceStats(source, followSymlinks: options.followSymlinks)

            if sourceStats.type == .directory {
                throw .isDirectory
            }

            try handleDestination(destination, overwrite: options.overwrite)

            if !options.followSymlinks, case .link(.symbolic) = sourceStats.type {
                try copySymlink(from: source, to: destination)
                return
            }

            try unsafe source.withUnsafePointer { sourcePointer throws(Windows.Kernel.File.Copy.Error) in
                try unsafe destination.withUnsafePointer { destinationPointer throws(Windows.Kernel.File.Copy.Error) in
                    try unsafe Microsoft.Windows.`32`.Kernel.File.Copy.copy(
                        from: sourcePointer,
                        to: destinationPointer,
                        existing: .kept
                    )
                }
            }
        }
    }

    extension Windows.Kernel.File.Copy {
        private static func getSourceStats(
            _ source: borrowing Path.Borrowed,
            followSymlinks: Bool
        ) throws(Windows.Kernel.File.Copy.Error) -> Windows.Kernel.File.Stats {
            do throws(Windows.Kernel.File.Stats.Error) {
                if followSymlinks {
                    return try Windows.Kernel.File.Stats.get(path: source)
                }
                return try Windows.Kernel.File.Stats.lget(path: source)
            } catch let error {

                if case .platform(let platformError) = error,
                    platformError.code == .ERROR_FILE_NOT_FOUND || platformError.code == .ERROR_PATH_NOT_FOUND
                {
                    throw .sourceNotFound
                }

                throw .operation("stat failed: \(error)")
            }
        }
    }

    extension Windows.Kernel.File.Copy {
        private static func handleDestination(
            _ destination: borrowing Path.Borrowed,
            overwrite: Bool
        ) throws(Windows.Kernel.File.Copy.Error) {

            guard overwrite else {
                return
            }

            let destStats: Windows.Kernel.File.Stats?
            do throws(Windows.Kernel.File.Stats.Error) {
                destStats = try Windows.Kernel.File.Stats.lget(path: destination)
            } catch {

                destStats = nil
            }

            guard let stats = destStats else {
                return
            }

            if stats.type == .directory {
                throw .isDirectory
            }

            do throws(Windows.Kernel.File.Delete.Error) {
                try Windows.Kernel.File.Delete.delete(destination)
            } catch let error {
                throw .unlink(error)
            }
        }
    }

    extension Windows.Kernel.File.Copy {
        private static func copySymlink(
            from source: borrowing Path.Borrowed,
            to destination: borrowing Path.Borrowed
        ) throws(Windows.Kernel.File.Copy.Error) {

            let created: Swift.Result<Void, Windows.Kernel.Link.Symbolic.Error>
            do throws(Windows.Kernel.Link.Symbolic.Error) {
                created = try Windows.Kernel.Link.Symbolic.target(
                    at: source,
                    string: { view in
                        let target = unsafe Path.Borrowed(view.pointer, count: Cardinal(UInt(view.count)))
                        do throws(Windows.Kernel.Link.Symbolic.Error) {
                            try Windows.Kernel.Link.Symbolic.create(target: target, at: destination)
                            return .success(())
                        } catch {
                            return .failure(error)
                        }
                    }
                )
            } catch let error {

                throw .operation("readlink failed: \(error)")
            }

            if case .failure(let error) = created {
                if case .exists = error {
                    throw .destinationExists
                }
                throw .operation("symlink create failed: \(error)")
            }
        }
    }
#endif
