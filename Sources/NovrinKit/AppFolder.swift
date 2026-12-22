import Foundation

/// Where an app keeps its own files. Only the user can read them.
public struct AppFolder: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    /// `~/Library/Application Support/<name>`. A debug build uses `NOVRIN_DATA` instead when it is set,
    /// so trying things out never touches real data.
    public init(app name: String) {
        #if DEBUG
        if let test = ProcessInfo.processInfo.environment["NOVRIN_DATA"], !test.isEmpty {
            url = URL(fileURLWithPath: test, isDirectory: true).appendingPathComponent(name, isDirectory: true)
            return
        }
        #endif
        url = URL.applicationSupportDirectory.appendingPathComponent(name, isDirectory: true)
    }

    public func folder(_ name: String) -> AppFolder { AppFolder(url: url.appendingPathComponent(name, isDirectory: true)) }
    public func file(_ name: String) -> URL { url.appendingPathComponent(name) }

    public func create() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    /// Writes through a temporary file, so a crash never leaves half a file. The result is readable by the user only.
    public func write(_ data: Data, to name: String) throws {
        try create()
        let target = file(name)
        let temporary = file(".\(name).\(UUID().uuidString)")
        guard FileManager.default.createFile(atPath: temporary.path, contents: data, attributes: [.posixPermissions: 0o600]) else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: target.path])
        }
        guard rename(temporary.path, target.path) == 0 else {
            let code = errno
            try? FileManager.default.removeItem(at: temporary)
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code), userInfo: [NSFilePathErrorKey: target.path])
        }
    }
}
