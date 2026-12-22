import Foundation

/// One Codable value in one JSON file.
public struct JSONStore<Value: Codable & Sendable>: Sendable {
    public enum Loaded: Sendable {
        case value(Value)
        /// There is no file yet.
        case missing
        /// The file could not be understood. It was moved to `keptAt`, never deleted.
        case damaged(keptAt: URL)
    }

    public let folder: AppFolder
    public let name: String

    public init(folder: AppFolder, name: String) {
        self.folder = folder
        self.name = name
    }

    /// Throws only when the file is there but cannot be read or moved aside; saving then would lose it.
    public func load() throws -> Loaded {
        let url = folder.file(name)
        let data: Data
        do { data = try Data(contentsOf: url) } catch CocoaError.fileReadNoSuchFile { return .missing }
        do {
            return .value(try Self.decoder.decode(Value.self, from: data))
        } catch {
            let kept = folder.file("\(name).damaged-\(UUID().uuidString.prefix(8))")
            try FileManager.default.moveItem(at: url, to: kept)
            return .damaged(keptAt: kept)
        }
    }

    public func save(_ value: Value) throws { try folder.write(try Self.encoder.encode(value), to: name) }

    public static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        e.dateEncodingStrategy = .iso8601
        return e
    }

    public static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
