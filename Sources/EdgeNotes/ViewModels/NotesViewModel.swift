
import Foundation
import SwiftUI

@MainActor
final class NotesViewModel: ObservableObject {

    @Published private(set) var notes: [Note] = []

    @Published var selectedNoteID: UUID?
    @Published var showingArchived = false
    @Published var searchText = ""
    @Published var persistenceError: String?

    @Published private(set) var storageDirectoryPath = ""

    private var store: NoteStore

    private let bookmarkKey = "EdgeNotes.StorageDirectoryBookmark"

    // MARK: - Initialization

    init(store: NoteStore? = nil) {

        let resolvedStore: NoteStore

        do {
            resolvedStore = try store ?? Self.makeInitialStore()
        } catch {
            do {
                resolvedStore = try LocalJSONNoteStore()
                persistenceError =
                    "Couldn't access the selected storage folder. Using the default folder instead. \(error.localizedDescription)"
            } catch {
                fatalError(
                    "Unable to initialize note storage: \(error.localizedDescription)"
                )
            }
        }

        self.store = resolvedStore
        self.storageDirectoryPath = resolvedStore.directoryURL.path

        do {
            self.notes = try resolvedStore.load().sorted {
                $0.updatedAt > $1.updatedAt
            }

            self.selectedNoteID = self.notes.first?.id
        } catch {
            self.persistenceError =
                "Couldn't load saved notes: \(error.localizedDescription)"
        }
    }

    // MARK: - Initial Storage

    private static func makeInitialStore() throws -> NoteStore {

        let bookmarkKey = "EdgeNotes.StorageDirectoryBookmark"

        guard let bookmarkData = UserDefaults.standard.data(
            forKey: bookmarkKey
        ) else {
            return try LocalJSONNoteStore()
        }

        var isStale = false

        do {
            let directoryURL = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )

            let resolvedStore = try LocalJSONNoteStore(
                directoryURL: directoryURL
            )

            if isStale {
                let refreshedBookmark = try directoryURL.bookmarkData(
                    options: [.withSecurityScope],
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )

                UserDefaults.standard.set(
                    refreshedBookmark,
                    forKey: bookmarkKey
                )
            }

            return resolvedStore

        } catch {
            // If the bookmark is no longer valid, use default storage.
            UserDefaults.standard.removeObject(forKey: bookmarkKey)
            return try LocalJSONNoteStore()
        }
    }

    // MARK: - Visible Notes

    var visibleNotes: [Note] {

        notes
            .filter { $0.isArchived == showingArchived }
            .filter { note in
                searchText.isEmpty ||
                note.title.localizedCaseInsensitiveContains(searchText) ||
                note.content.localizedCaseInsensitiveContains(searchText)
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    var selectedNote: Note? {
        notes.first { $0.id == selectedNoteID }
    }

    // MARK: - Create

    func createNote() {

        let note = Note()

        notes.insert(note, at: 0)
        showingArchived = false
        selectedNoteID = note.id

        persist()
    }

    // MARK: - Update

    func updateNote(
        id: UUID,
        title: String? = nil,
        content: String? = nil,
        color: NoteColor? = nil
    ) {

        guard let index = notes.firstIndex(where: {
            $0.id == id
        }) else {
            return
        }

        if let title {
            notes[index].title = title
        }

        if let content {
            notes[index].content = content
        }

        if let color {
            notes[index].color = color
        }

        notes[index].updatedAt = .now

        persist()
    }

    // MARK: - Archive

    func toggleArchive(_ note: Note) {

        guard let index = notes.firstIndex(where: {
            $0.id == note.id
        }) else {
            return
        }

        notes[index].isArchived.toggle()
        notes[index].updatedAt = .now

        if selectedNoteID == note.id {
            selectedNoteID = nil
        }

        persist()
    }

    // MARK: - Delete

    func deleteNote(_ note: Note) {

        notes.removeAll {
            $0.id == note.id
        }

        if selectedNoteID == note.id {
            selectedNoteID = visibleNotes.first?.id
        }

        persist()
    }

    // MARK: - Change Storage Directory

    func changeStorageDirectory(to directoryURL: URL) {

        do {
            let newStore = try LocalJSONNoteStore(
                directoryURL: directoryURL
            )

            // If the destination already contains notes,
            // merge them with the current notes using their UUIDs.
            var mergedNotes = notes

            if newStore.hasStoredNotes {

                let existingNotes = try newStore.load()

                var notesByID = Dictionary(
                    uniqueKeysWithValues: existingNotes.map {
                        ($0.id, $0)
                    }
                )

                for note in notes {
                    notesByID[note.id] = note
                }

                mergedNotes = Array(notesByID.values).sorted {
                    $0.updatedAt > $1.updatedAt
                }
            }

            // Save successfully before switching stores.
            try newStore.save(mergedNotes)

            // Create a bookmark so access survives app restarts.
            let bookmarkData = try directoryURL.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )

            // Switch to the new store.
            store = newStore
            notes = mergedNotes
            storageDirectoryPath = directoryURL.path

            UserDefaults.standard.set(
                bookmarkData,
                forKey: bookmarkKey
            )

            persistenceError = nil

        } catch {
            persistenceError =
                "Couldn't change storage location: \(error.localizedDescription)"
        }
    }

    // MARK: - Reset Storage Directory

    func resetStorageDirectory() {

        do {
            let defaultStore = try LocalJSONNoteStore()

            // Preserve existing notes in the default location.
            var mergedNotes = notes

            if defaultStore.hasStoredNotes {

                let existingNotes = try defaultStore.load()

                var notesByID = Dictionary(
                    uniqueKeysWithValues: existingNotes.map {
                        ($0.id, $0)
                    }
                )

                for note in notes {
                    notesByID[note.id] = note
                }

                mergedNotes = Array(notesByID.values).sorted {
                    $0.updatedAt > $1.updatedAt
                }
            }

            try defaultStore.save(mergedNotes)

            store = defaultStore
            notes = mergedNotes
            storageDirectoryPath = defaultStore.directoryURL.path

            UserDefaults.standard.removeObject(
                forKey: bookmarkKey
            )

            persistenceError = nil

        } catch {
            persistenceError =
                "Couldn't restore the default storage location: \(error.localizedDescription)"
        }
    }

    // MARK: - Persistence

    private func persist() {

        do {
            try store.save(notes)
            persistenceError = nil
        } catch {
            persistenceError =
                "Couldn't save notes: \(error.localizedDescription)"
        }
    }
}
