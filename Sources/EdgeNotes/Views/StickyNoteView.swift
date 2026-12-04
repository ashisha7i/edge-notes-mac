import AppKit
import SwiftUI

struct StickyNoteView: View {

    @ObservedObject var viewModel: NotesViewModel

    let noteID: UUID
    let onClose: () -> Void

    @State private var showingDeleteConfirmation = false

    private var note: Note? {
        viewModel.notes.first {
            $0.id == noteID
        }
    }

    // MARK: - Bindings

    private var titleBinding: Binding<String> {
        Binding(
            get: {
                viewModel.notes.first {
                    $0.id == noteID
                }?.title ?? ""
            },
            set: { newValue in
                viewModel.updateNote(
                    id: noteID,
                    title: newValue
                )
            }
        )
    }

    private var contentBinding: Binding<String> {
        Binding(
            get: {
                viewModel.notes.first {
                    $0.id == noteID
                }?.content ?? ""
            },
            set: { newValue in
                viewModel.updateNote(
                    id: noteID,
                    content: newValue
                )
            }
        )
    }

    private var colorBinding: Binding<NoteColor> {
        Binding(
            get: {
                viewModel.notes.first {
                    $0.id == noteID
                }?.color ?? .yellow
            },
            set: { newValue in
                viewModel.updateNote(
                    id: noteID,
                    color: newValue
                )
            }
        )
    }

    // MARK: - Body

    var body: some View {
        Group {
            if let note {
                noteEditor(note)
            } else {
                Text("This note no longer exists.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(
            minWidth: 260,
            minHeight: 200
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 14)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(
                    Color.black.opacity(0.10),
                    lineWidth: 1
                )
        )
    }

    // MARK: - Editor

    private func noteEditor(_ note: Note) -> some View {
        VStack(spacing: 0) {

            // Header / drag area

            HStack(spacing: 9) {

                // Dedicated drag handle
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.45))
                    .padding(.trailing, 2)
                    .overlay(WindowDragHandle())
                    .help("Drag to move note")

                Circle()
                    .fill(note.color.swiftUIColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(
                                Color.black.opacity(0.15),
                                lineWidth: 1
                            )
                    )
                    .overlay(WindowDragHandle())

                TextField(
                    "Note title",
                    text: titleBinding
                )
                .font(.system(size: 15, weight: .semibold))
                .textFieldStyle(.plain)

                Spacer(minLength: 4)

                // Color selection

                Menu {
                    ForEach(NoteColor.allCases) { color in
                        Button {
                            colorBinding.wrappedValue = color
                        } label: {
                            HStack {
                                Text(color.title)

                                if color == note.color {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "paintpalette")
                        .font(.system(size: 14))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Change note color")

                // Close note

                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.plain)
                .help("Close note")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(
                ZStack {
                    Color.black.opacity(0.035)
                    WindowDragHandle()
                }
            )

            Divider()
                .overlay(Color.black.opacity(0.08))

            // Note content

            TextEditor(text: contentBinding)
                .font(.system(size: 14))
                .scrollContentBackground(.hidden)
                .padding(9)
                .background(Color.white.opacity(0.15))

            Divider()
                .overlay(Color.black.opacity(0.08))

            // Footer

            HStack {

                Text("Updated \(note.updatedAt, style: .relative) ago")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    viewModel.toggleArchive(note)
                    onClose()
                } label: {
                    Image(systemName: "archivebox")
                }
                .buttonStyle(.plain)
                .help("Archive note")

                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
                .help("Delete note")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
        }
        .foregroundStyle(Color.black.opacity(0.85))
        .background(note.color.swiftUIColor)
        .alert("Delete Note?", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                viewModel.deleteNote(note)
                onClose()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete \"\(note.displayTitle)\"? This action cannot be undone.")
        }
    }
}

// MARK: - Window Drag Handle

private struct WindowDragHandle: NSViewRepresentable {

    func makeNSView(context: Context) -> DragHandleNSView {
        DragHandleNSView()
    }

    func updateNSView(_ nsView: DragHandleNSView, context: Context) {}
}

private final class DragHandleNSView: NSView {

    override var mouseDownCanMoveWindow: Bool { true }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}
