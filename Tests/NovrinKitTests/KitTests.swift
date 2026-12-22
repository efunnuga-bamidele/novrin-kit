import Carbon.HIToolbox
import Foundation
import Testing
@testable import NovrinKit

struct Note: Codable, Equatable, Sendable { var text: String; var at: Date }

func temporaryFolder() -> AppFolder {
    AppFolder(url: FileManager.default.temporaryDirectory.appendingPathComponent("novrin-kit-\(UUID().uuidString)", isDirectory: true))
}

@Suite struct StoreTests {
    @Test func savesAndLoads() throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder.url) }
        let store = JSONStore<Note>(folder: folder, name: "note.json")
        guard case .missing = try store.load() else { Issue.record("expected missing"); return }
        let note = Note(text: "a/b é", at: Date(timeIntervalSince1970: 1_000))
        try store.save(note)
        try store.save(note)
        guard case .value(let back) = try store.load() else { Issue.record("expected a value"); return }
        #expect(back == note)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.url.path) == ["note.json"])
    }

    @Test func onlyTheUserCanRead() throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder.url) }
        try folder.write(Data("x".utf8), to: "a")
        func mode(_ p: String) throws -> Int? { try FileManager.default.attributesOfItem(atPath: p)[.posixPermissions] as? Int }
        #expect(try mode(folder.file("a").path) == 0o600)
        #expect(try mode(folder.url.path) == 0o700)
    }

    @Test func damagedFileIsKept() throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder.url) }
        try folder.write(Data("{half".utf8), to: "note.json")
        guard case .damaged(let kept) = try JSONStore<Note>(folder: folder, name: "note.json").load() else { Issue.record("expected damaged"); return }
        #expect(try String(contentsOf: kept, encoding: .utf8) == "{half")
    }
}

@MainActor @Suite struct ShortcutTests {
    @Test func labelsAndRules() {
        let combo = KeyCombo(keyCode: UInt16(kVK_Space), command: true, option: true, control: true, shift: true)
        #expect(combo.label == "⌃⌥⇧⌘Space")
        #expect(combo.isUsable)
        #expect(!KeyCombo(keyCode: 9, shift: true).isUsable)
    }

    @Test func findsTheKeyThatTypesV() throws {
        let key = try #require(KeyLayout.keyCode(typing: "v"))
        #expect(KeyLayout.character(for: key, command: true) == "v")
    }
}
