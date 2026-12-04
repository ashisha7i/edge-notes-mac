
import SwiftUI

struct EdgeDeckView: View {

    @ObservedObject var viewModel: NotesViewModel
    @ObservedObject var controller: EdgeDeckController

    let noteWindowManager: StickyNoteWindowManager

    var body: some View {

        Group {

            if controller.isExpanded {

                expandedDeck

            } else {

                collapsedPill
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(
                cornerRadius: controller.isExpanded ? 14 : 7
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: controller.isExpanded ? 14 : 7
            )
            .stroke(
                Color.primary.opacity(0.12),
                lineWidth: 1
            )
        )
        .clipShape(
            RoundedRectangle(
                cornerRadius: controller.isExpanded ? 14 : 7
            )
        )
        .onHover { hovering in
            controller.pointerChanged(hovering)
        }
        .onChange(of: viewModel.visibleNotes.count) { _ in
            controller.refreshFrame()
        }
        .onChange(of: viewModel.showingArchived) { _ in
            controller.refreshFrame()
        }
    }

    // MARK: - Collapsed pill

    private var collapsedPill: some View {

        Button {
            controller.setExpanded(true)
        } label: {

            VStack(spacing: 5) {

                if viewModel.visibleNotes.isEmpty {

                    Capsule()
                        .fill(Color.secondary)
                        .frame(width: 5, height: 18)

                } else {

                    ForEach(
                        Array(viewModel.visibleNotes.prefix(5))
                    ) { note in

                        Capsule()
                            .fill(note.color.swiftUIColor)
                            .frame(width: 5, height: 12)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Open notes")
    }

    // MARK: - Expanded deck

    private var expandedDeck: some View {

        VStack(spacing: 0) {

            header

            Divider()

            if viewModel.visibleNotes.isEmpty {

                emptyState

            } else {

                ScrollView {

                    LazyVStack(spacing: 7) {

                        ForEach(viewModel.visibleNotes) { note in

                            noteTab(note)
                        }
                    }
                    .padding(9)
                }
            }

            Divider()

            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Header

    private var header: some View {

        HStack(spacing: 8) {

            Image(systemName: "note.text")
                .font(.system(size: 15, weight: .semibold))

            Text("My Notes")
                .font(.system(size: 14, weight: .semibold))

            Spacer()

            Button {
                controller.togglePinned()
            } label: {

                Image(
                    systemName: controller.isPinned
                        ? "pin.fill"
                        : "pin"
                )
                .foregroundStyle(
                    controller.isPinned
                        ? Color.accentColor
                        : Color.secondary
                )
            }
            .buttonStyle(.plain)
            .help(
                controller.isPinned
                    ? "Unpin notes"
                    : "Pin notes open"
            )

        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
    }

    // MARK: - Individual note tab

    private func noteTab(_ note: Note) -> some View {

        Button {

            noteWindowManager.open(noteID: note.id)

        } label: {

            HStack(spacing: 9) {

                RoundedRectangle(cornerRadius: 3)
                    .fill(note.color.swiftUIColor)
                    .frame(width: 6, height: 34)

                VStack(alignment: .leading, spacing: 3) {

                    Text(note.displayTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(note.preview)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                note.color.swiftUIColor.opacity(0.35),
                in: RoundedRectangle(cornerRadius: 8)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Open \(note.displayTitle)")
    }

    // MARK: - Empty state

    private var emptyState: some View {

        VStack(spacing: 8) {

            Image(systemName: "note.text")
                .font(.system(size: 26))
                .foregroundStyle(.secondary)

            Text("No notes here")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            Button("Create a note") {
                createNote()
            }
            .font(.system(size: 12))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Footer

    private var footer: some View {

        HStack {

            Button {
                viewModel.showingArchived.toggle()
            } label: {

                Label(
                    viewModel.showingArchived
                        ? "Active notes"
                        : "Archive",
                    systemImage: viewModel.showingArchived
                        ? "note.text"
                        : "archivebox"
                )
                .font(.system(size: 11))
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                createNote()
            } label: {

                Label(
                    "New",
                    systemImage: "plus.circle.fill"
                )
                .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
    }

    // MARK: - Create note

    private func createNote() {

        viewModel.createNote()

        if let note = viewModel.selectedNote {
            noteWindowManager.open(noteID: note.id)
        }
    }
}
