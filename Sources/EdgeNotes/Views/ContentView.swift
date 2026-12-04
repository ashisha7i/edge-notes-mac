import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: NotesViewModel
    @State private var notePendingDeletion: Note?

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 190, ideal: 220)
        } content: {
            noteList
                .navigationSplitViewColumnWidth(min: 230, ideal: 280)
        } detail: {
            if let note = viewModel.selectedNote, note.isArchived == viewModel.showingArchived {
                NoteEditorView(note: note, viewModel: viewModel)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "note.text")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary)
                    Text("Select a Note")
                        .font(.title2)
                    Text("Choose a note or create a new one.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    viewModel.createNote()
                } label: {
                    Label("New Note", systemImage: "square.and.pencil")
                }
                .help("Create a new note (⌘N)")
            }
        }
        .alert(
            "Storage Notice",
            isPresented: Binding(
                get: { viewModel.persistenceError != nil },
                set: { if !$0 { viewModel.persistenceError = nil } }
            )
        ) {
            Button("OK", role: .cancel) { viewModel.persistenceError = nil }
        } message: {
            Text(viewModel.persistenceError ?? "")
        }
        .alert(
            "Delete Note?",
            isPresented: Binding(
                get: { notePendingDeletion != nil },
                set: { if !$0 { notePendingDeletion = nil } }
            ),
            presenting: notePendingDeletion
        ) { note in
            Button("Delete", role: .destructive) {
                viewModel.deleteNote(note)
                notePendingDeletion = nil
            }
            Button("Cancel", role: .cancel) {
                notePendingDeletion = nil
            }
        } message: { note in
            Text("Are you sure you want to delete \"\(note.displayTitle)\"? This action cannot be undone.")
        }
    }

    private var sidebar: some View {
        List {
            Label("All Notes", systemImage: "note.text")
                .tag(false)
                .onTapGesture { viewModel.showingArchived = false }

            Label("Archived", systemImage: "archivebox")
                .tag(true)
                .onTapGesture { viewModel.showingArchived = true }
        }
        .listStyle(.sidebar)
        .navigationTitle("EdgeNotes")
    }

    private var noteList: some View {
        VStack(spacing: 0) {
            TextField("Search notes", text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)
                .padding(10)

            List(selection: $viewModel.selectedNoteID) {
                ForEach(viewModel.visibleNotes) { note in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(note.displayTitle)
                            .font(.headline)
                            .lineLimit(1)
                        Text(note.preview)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        Text(note.updatedAt, style: .relative)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 4)
                    .tag(note.id)
                    .contextMenu {
                        Button(viewModel.showingArchived ? "Restore" : "Archive") {
                            viewModel.toggleArchive(note)
                        }
                        Button("Delete", role: .destructive) {
                            notePendingDeletion = note
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
        .navigationTitle(viewModel.showingArchived ? "Archived" : "Notes")
    }
}
