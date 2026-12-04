import SwiftUI
import AppKit

struct StorageSettingsView: View {

    @ObservedObject var viewModel: NotesViewModel

    var body: some View {
        Form {

            Section("Notes Storage") {

                Text("Choose where EdgeNotes stores your notes.")
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 6) {

                    Text("Current Location")
                        .font(.headline)

                    Text(viewModel.storageDirectoryPath)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 6)

                HStack {

                    Button("Choose Folder…") {
                        chooseFolder()
                    }

                    Button("Restore Default") {
                        viewModel.resetStorageDirectory()
                    }
                }
            }

            if let error = viewModel.persistenceError {
                Section("Storage Error") {
                    Text(error)
                        .foregroundStyle(.red)
                        .textSelection(.enabled)
                }
            }
        }
        .padding(20)
        .frame(width: 480)
    }

    // MARK: - Folder Picker

    private func chooseFolder() {

        let panel = NSOpenPanel()

        panel.title = "Choose Notes Storage Folder"
        panel.message = "Select the folder where EdgeNotes should save notes."
        panel.prompt = "Choose"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.directoryURL = URL(
            fileURLWithPath: viewModel.storageDirectoryPath,
            isDirectory: true
        )

        guard panel.runModal() == .OK,
              let selectedURL = panel.url else {
            return
        }

        viewModel.changeStorageDirectory(to: selectedURL)
    }
}
