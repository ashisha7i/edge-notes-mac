
import SwiftUI
import AppKit

// MARK: - Shared App Runtime

@MainActor
final class AppRuntime: ObservableObject {

    static let shared = AppRuntime()

    @Published var viewModel: NotesViewModel?

    private init() {}
}

// MARK: - Main App

@main
struct EdgeNotesApp: App {

    @NSApplicationDelegateAdaptor(
        EdgeNotesAppDelegate.self
    )
    private var appDelegate

    var body: some Scene {

        Settings {
            StorageSettingsHost()
        }
    }
}

// MARK: - Settings Host

@MainActor
private struct StorageSettingsHost: View {

    @ObservedObject private var runtime = AppRuntime.shared

    var body: some View {

        Group {
            if let viewModel = runtime.viewModel {

                StorageSettingsView(
                    viewModel: viewModel
                )

            } else {

                ProgressView("Loading EdgeNotes…")
                    .frame(width: 480, height: 200)
            }
        }
    }
}

// MARK: - Application Delegate

@MainActor
final class EdgeNotesAppDelegate: NSObject, NSApplicationDelegate {

    private var noteWindowManager: StickyNoteWindowManager?
    private var deckController: EdgeDeckController?

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        let showDockIcon = UserDefaults.standard.object(
            forKey: "showDockIcon"
        ) as? Bool ?? true
        setDockIconVisible(showDockIcon)

        let model = NotesViewModel()

        // Publish the model so Settings can observe it.
        AppRuntime.shared.viewModel = model

        let noteWindows = StickyNoteWindowManager(
            viewModel: model
        )

        let deck = EdgeDeckController(
            viewModel: model,
            noteWindowManager: noteWindows
        )

        noteWindowManager = noteWindows
        deckController = deck

        deck.show()
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows: Bool
    ) -> Bool {

        deckController?.show()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        false
    }

    // MARK: - Dock Icon

    func setDockIconVisible(_ visible: Bool) {

        NSApp.setActivationPolicy(
            visible ? .regular : .accessory
        )
    }
}

