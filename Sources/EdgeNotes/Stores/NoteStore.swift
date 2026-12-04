import Foundation

protocol NoteStore {
    func load() throws -> [Note]
    func save(_ notes: [Note]) throws
    var directoryURL: URL { get }
    var hasStoredNotes: Bool { get }
}

final class LocalJSONNoteStore: NoteStore {

    private let fileURL: URL
    let directoryURL: URL

    private var hasSecurityScopeAccess = false

    // MARK: - Default Storage

    init(fileManager: FileManager = .default) throws {

        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )

        let appDirectory = appSupport
            .appendingPathComponent("EdgeNotes", isDirectory: true)

        try fileManager.createDirectory(
            at: appDirectory,
            withIntermediateDirectories: true
        )

        directoryURL = appDirectory
        fileURL = appDirectory.appendingPathComponent("notes.json")
    }

    // MARK: - Custom Storage Directory

    init(directoryURL: URL) throws {

        self.directoryURL = directoryURL

        hasSecurityScopeAccess =
            directoryURL.startAccessingSecurityScopedResource()

        do {
            try FileManager.default.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true
            )
        } catch {
            if hasSecurityScopeAccess {
                directoryURL.stopAccessingSecurityScopedResource()
            }
            throw error
        }

        fileURL = directoryURL.appendingPathComponent("notes.json")
    }

    deinit {
        if hasSecurityScopeAccess {
            directoryURL.stopAccessingSecurityScopedResource()
        }
    }

    // MARK: - Storage Status

    var hasStoredNotes: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
    }

    // MARK: - Load

    func load() throws -> [Note] {

        guard hasStoredNotes else {
            return []
        }

        let data = try Data(contentsOf: fileURL)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        return try decoder.decode([Note].self, from: data)
    }

    // MARK: - Save

    func save(_ notes: [Note]) throws {

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        let data = try encoder.encode(notes)

        try data.write(to: fileURL, options: .atomic)
    }
}
