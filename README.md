# EdgeNotes

A native macOS notes app starter, built with SwiftUI and AppKit.

## Current starter features

- Create, edit, and delete notes
- Note colors
- All Notes and Archived views
- Automatic local JSON persistence in Application Support
- Project settings prepared for Intel (`x86_64`) and Apple Silicon (`arm64`)

## Requirements

- Full Xcode 26.x (for development on an Intel Mac, use Xcode 26 or earlier)
- macOS 13 SDK or later
- VS Code
- XcodeGen (`brew install xcodegen`)

## Generate and open the Xcode project

From this folder:

```bash
xcodegen generate
open EdgeNotes.xcodeproj
```

In Xcode, select the **EdgeNotes** scheme and run it.

You can also build from Terminal after Xcode is installed and selected:

```bash
xcodebuild -project EdgeNotes.xcodeproj \
  -scheme EdgeNotes \
  -configuration Debug \
  -destination 'platform=macOS' build
```

## Check the development environment

```bash
sw_vers
uname -m
system_profiler SPHardwareDataType | grep -E 'Model Name|Model Identifier|Processor Name'
xcodebuild -version
xcode-select -p
```

For a Universal build, inspect the built executable with:

```bash
lipo -archs /path/to/EdgeNotes.app/Contents/MacOS/EdgeNotes
```

Expected architectures: `x86_64 arm64`.

## Important: iCloud Drive sync

This starter currently saves locally. The storage layer is isolated behind `NoteStore`, so we can add an iCloud Drive-backed implementation without coupling cloud behavior to the UI.

iCloud sync is the next implementation step. It requires an Apple Developer signing team, an iCloud container identifier, the iCloud entitlement, and conflict-safe file coordination. Do not put a live SQLite database or an ordinary shared JSON file directly in iCloud Drive and assume concurrent edits will merge safely.

## Project layout

```text
EdgeNotes/
├── .gitignore
├── project.yml
├── README.md
├── EdgeNotes.xcodeproj/
└── Sources/
    └── EdgeNotes/
        ├── App/
        │   ├── AppSettings.swift
        │   └── EdgeNotesApp.swift
        ├── Extensions/
        │   └── NoteColor+SwiftUI.swift
        ├── Models/
        │   └── Note.swift
        ├── Resources/
        │   └── Assets.xcassets/
        ├── Stores/
        │   └── NoteStore.swift
        ├── ViewModels/
        │   └── NotesViewModel.swift
        ├── Views/
        │   ├── ContentView.swift
        │   ├── EdgeDeckView.swift
        │   ├── NoteEditorView.swift
        │   ├── StickyNoteView.swift
        │   └── StorageSettingsView.swift
        └── Windows/
            ├── EdgeDeckController.swift
            └── StickyNoteWindowManager.swift
```
