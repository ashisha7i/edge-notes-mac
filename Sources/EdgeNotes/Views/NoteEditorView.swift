import SwiftUI

struct NoteEditorView: View {
    let note: Note
    @ObservedObject var viewModel: NotesViewModel
    @State private var showingDeleteConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                TextField(
                    "Note title",
                    text: Binding(
                        get: { currentNote.title },
                        set: { viewModel.updateNote(id: note.id, title: $0) }
                    )
                )
                .font(.title2.weight(.semibold))
                .textFieldStyle(.plain)

                Spacer()

                Menu {
                    ForEach(NoteColor.allCases) { color in
                        Button {
                            viewModel.updateNote(id: note.id, color: color)
                        } label: {
                            if currentNote.color == color {
                                Label(color.title, systemImage: "checkmark")
                            } else {
                                Text(color.title)
                            }
                        }
                    }
                } label: {
                    Label("Color", systemImage: "circle.lefthalf.filled")
                }
                .help("Change note color")

                Button {
                    viewModel.toggleArchive(currentNote)
                } label: {
                    Label(
                        currentNote.isArchived ? "Restore" : "Archive",
                        systemImage: currentNote.isArchived ? "tray.and.arrow.up" : "archivebox"
                    )
                }
            }

            TextEditor(
                text: Binding(
                    get: { currentNote.content },
                    set: { viewModel.updateNote(id: note.id, content: $0) }
                )
            )
            .font(.body)
            .scrollContentBackground(.hidden)
            .padding(8)
            .background(colorFor(currentNote.color).opacity(0.18))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            HStack {
                Text("Updated \(currentNote.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
        .padding(20)
        .alert("Delete Note?", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                viewModel.deleteNote(currentNote)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete \"\(currentNote.displayTitle)\"? This action cannot be undone.")
        }
    }

    private var currentNote: Note {
        viewModel.notes.first(where: { $0.id == note.id }) ?? note
    }

    private func colorFor(_ color: NoteColor) -> Color {
        switch color {
        case .yellow: return .yellow
        case .blue: return .blue
        case .green: return .green
        case .pink: return .pink
        case .purple: return .purple
        }
    }
}
