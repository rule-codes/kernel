import Kernel_Test_Support
import Testing

@testable import Kernel

private func reading(
    _ platform: Kernel.Folder.Platform,
    _ variables: [Swift.String: Swift.String] = [:],
    account: Swift.String? = nil,
    known: [Kernel.Folder.Known: Swift.String] = [:],
    files: [Swift.String: Swift.String] = [:]
) -> Kernel.Folder.Reading {
    Kernel.Folder.Reading(
        platform: platform,
        variable: { variables[$0] },
        account: { account },
        known: { known[$0] },
        contents: { files[$0] }
    )
}

private let userDirectories = """
    # XDG_DOCUMENTS_DIR="/commented"
    XDG_DOCUMENTS_DIR="$HOME/Papers"
    XDG_DOWNLOAD_DIR="/data/in \\"box\\"/"
    XDG_DESKTOP_DIR="$HOME/"

    """

@Suite struct `Kernel.Folder Tests` {
    @Test func `Darwin keeps every folder under home`() {
        let source = reading(.darwin, ["HOME": "/Users/a", "XDG_CACHE_HOME": "/no"])
        let expected: [Kernel.Folder: Swift.String] = [
            .home: "/Users/a",
            .caches: "/Users/a/Library/Caches",
            .settings: "/Users/a/Library/Application Support",
            .data: "/Users/a/Library/Application Support",
            .state: "/Users/a/Library/Application Support",
            .logs: "/Users/a/Library/Logs",
            .temporary: "/tmp",
            .documents: "/Users/a/Documents",
            .downloads: "/Users/a/Downloads",
            .desktop: "/Users/a/Desktop",
        ]
        for folder in Kernel.Folder.allCases {
            #expect(folder.text(reading: source) == expected[folder])
        }
    }

    @Test func `XDG takes each base folder from its variable`() {
        let source = reading(
            .xdg,
            [
                "HOME": "/home/a", "XDG_CACHE_HOME": "/c", "XDG_CONFIG_HOME": "/s", "XDG_DATA_HOME": "/d",
                "XDG_STATE_HOME": "/t", "TMPDIR": "/m",
            ]
        )
        #expect(Kernel.Folder.home.text(reading: source) == "/home/a")
        #expect(Kernel.Folder.caches.text(reading: source) == "/c")
        #expect(Kernel.Folder.settings.text(reading: source) == "/s")
        #expect(Kernel.Folder.data.text(reading: source) == "/d")
        #expect(Kernel.Folder.state.text(reading: source) == "/t")
        #expect(Kernel.Folder.logs.text(reading: source) == "/t")
        #expect(Kernel.Folder.temporary.text(reading: source) == "/m")
    }

    @Test(arguments: [nil, "", "relative/folder"])
    func `an unset, empty or relative XDG variable leaves the default`(value: Swift.String?) {
        var variables = ["HOME": "/home/a"]
        for name in ["XDG_CACHE_HOME", "XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_STATE_HOME", "TMPDIR"] {
            variables[name] = value
        }
        let source = reading(.xdg, variables)
        #expect(Kernel.Folder.caches.text(reading: source) == "/home/a/.cache")
        #expect(Kernel.Folder.settings.text(reading: source) == "/home/a/.config")
        #expect(Kernel.Folder.data.text(reading: source) == "/home/a/.local/share")
        #expect(Kernel.Folder.state.text(reading: source) == "/home/a/.local/state")
        #expect(Kernel.Folder.logs.text(reading: source) == "/home/a/.local/state")
        #expect(Kernel.Folder.temporary.text(reading: source) == "/tmp")
    }

    @Test(arguments: [nil, "", "relative"])
    func `home comes from the user database without a usable HOME`(value: Swift.String?) {
        let variables = value.map { ["HOME": $0] } ?? [:]
        for platform in [Kernel.Folder.Platform.darwin, .xdg] {
            let source = reading(platform, variables, account: "/var/a")
            #expect(Kernel.Folder.home.text(reading: source) == "/var/a")
        }
    }

    @Test func `XDG reads documents and downloads from user-dirs`() {
        let source = reading(.xdg, ["HOME": "/home/a"], files: ["/home/a/.config/user-dirs.dirs": userDirectories])
        #expect(Kernel.Folder.documents.text(reading: source) == "/home/a/Papers")
        #expect(Kernel.Folder.downloads.text(reading: source) == "/data/in \"box\"")
        #expect(Kernel.Folder.desktop.text(reading: source) == nil)
    }

    @Test func `XDG looks for user-dirs in the settings folder`() {
        let source = reading(
            .xdg,
            ["HOME": "/home/a", "XDG_CONFIG_HOME": "/s"],
            files: ["/s/user-dirs.dirs": "XDG_DESKTOP_DIR=\"$HOME/Desk\"\r\nXDG_DESKTOP_DIR=\"relative\"\r\n"]
        )
        #expect(Kernel.Folder.desktop.text(reading: source) == "/home/a/Desk")
    }

    @Test func `Windows takes the variables, then the known folders`() {
        let known: [Kernel.Folder.Known: Swift.String] = [
            .profile: "C:\\U", .roaming: "C:\\R", .local: "C:\\L", .documents: "D:\\Docs",
            .downloads: "D:\\Down", .desktop: "D:\\Desk",
        ]
        let plain = reading(.windows, known: known)
        let expected: [Kernel.Folder: Swift.String] = [
            .home: "C:\\U", .caches: "C:\\L", .settings: "C:\\R", .data: "C:\\R", .state: "C:\\L", .logs: "C:\\L",
            .temporary: "C:\\L\\Temp", .documents: "D:\\Docs", .downloads: "D:\\Down", .desktop: "D:\\Desk",
        ]
        for folder in Kernel.Folder.allCases {
            #expect(folder.text(reading: plain) == expected[folder])
        }
        let set = reading(
            .windows,
            ["USERPROFILE": "E:\\a", "APPDATA": "E:\\r", "LOCALAPPDATA": "\\\\server\\l", "TEMP": "E:\\t"],
            known: known
        )
        #expect(Kernel.Folder.home.text(reading: set) == "E:\\a")
        #expect(Kernel.Folder.data.text(reading: set) == "E:\\r")
        #expect(Kernel.Folder.caches.text(reading: set) == "\\\\server\\l")
        #expect(Kernel.Folder.temporary.text(reading: set) == "E:\\t")
        let relative = reading(.windows, ["APPDATA": "r", "TMP": "", "TEMP": "t"], known: known)
        #expect(Kernel.Folder.data.text(reading: relative) == "C:\\R")
        #expect(Kernel.Folder.temporary.text(reading: relative) == "C:\\L\\Temp")
    }

    @Test func `without a home only the temporary folder is known`() {
        for platform in Kernel.Folder.Platform.allCases {
            let source = reading(platform)
            for folder in Kernel.Folder.allCases {
                let expected: Swift.String? = folder == .temporary && platform != .windows ? "/tmp" : nil
                #expect(folder.text(reading: source) == expected)
            }
        }
    }

    @Test func `an XDG variable answers without a home`() {
        let source = reading(.xdg, ["XDG_DATA_HOME": "/d", "XDG_CONFIG_HOME": "/s"], files: ["/s/user-dirs.dirs": userDirectories])
        #expect(Kernel.Folder.data.text(reading: source) == "/d")
        #expect(Kernel.Folder.documents.text(reading: source) == nil)
        #expect(Kernel.Folder.downloads.text(reading: source) == "/data/in \"box\"")
    }

    @Test func `a missing user-dirs file, entry or quote names no folder`() {
        for files in [[:], ["/home/a/.config/user-dirs.dirs": "XDG_DOCUMENTS_DIR=\"/open\nXDG_DOWNLOAD_DIR=/bare\nXDG_DESKTOP_DIR \"/none\"\n"]] {
            let source = reading(.xdg, ["HOME": "/home/a"], files: files)
            #expect(Kernel.Folder.documents.text(reading: source) == nil)
            #expect(Kernel.Folder.downloads.text(reading: source) == nil)
            #expect(Kernel.Folder.desktop.text(reading: source) == nil)
        }
    }

    @Test func `a folder without a text, or with one no path can hold, has no path`() {
        #expect(Kernel.Folder.home.path(reading: reading(.xdg)) == nil)
        #expect(Kernel.Folder.home.path(reading: reading(.xdg, ["HOME": "/home\0/a"])) == nil)
        #expect(Kernel.Folder.home.path(reading: reading(.xdg, ["HOME": "/home/a"]))?.portable == "/home/a")
    }

    @Test func `a separator stands once between a folder and its child`() {
        #expect(Kernel.Folder.Platform.xdg.join("/", "tmp") == "/tmp")
        #expect(Kernel.Folder.Platform.xdg.join("/home", "a") == "/home/a")
        #expect(Kernel.Folder.Platform.windows.join("C:\\", "Temp") == "C:\\Temp")
        #expect(Kernel.Folder.Platform.windows.isAbsolute("C:/Temp"))
        #expect(!Kernel.Folder.Platform.windows.isAbsolute("C:Temp"))
    }

    #if !os(Windows)
        @Test func `a user database that cannot be read names no home`() {
            #expect(Kernel.Folder.Reading.home { "/home/a" } == "/home/a")
            #expect(Kernel.Folder.Reading.home { () throws(CancellationError) in throw CancellationError() } == nil)
        }
    #endif

    @Test func `this system names an absolute home, data and temporary folder`() {
        for folder in [Kernel.Folder.home, .data, .temporary] {
            #expect(folder.path.map { Kernel.Folder.Platform.current.isAbsolute($0.string) } == true)
        }
    }

    #if !os(Windows)
        @Test func `the system reading reads a file and the user database`() {
            let system = Kernel.Folder.Reading.system
            #expect(system.account() != nil)
            #expect(system.contents("/nonexistent/user-dirs.dirs") == nil)
            let path = Kernel.Temporary.path(prefix: "folder-user-dirs")
            #expect(system.contents(path) == nil)
        }

        @Test func `the system reading gives the whole text of a file and nothing of a folder`() throws {
            let text = Swift.String(repeating: "XDG_DESKTOP_DIR=\"$HOME/Desk\"\n", count: 300)
            let file = try POSIX.Kernel.File.Test.temporary(content: text, prefix: "folder-user-dirs")
            defer { POSIX.Kernel.File.Test.delete(file) }
            #expect(Kernel.Folder.Reading.system.contents(file.path) == text)
            #expect(Kernel.Folder.Reading.system.contents(Kernel.Temporary.directory) == nil)
        }

        @Test(arguments: [Kernel.Folder.Known.profile, .roaming, .local, .documents, .downloads, .desktop])
        func `the system reading has no known folders outside Windows`(folder: Kernel.Folder.Known) {
            #expect(Kernel.Folder.Reading.system.known(folder) == nil)
        }
    #endif
}
