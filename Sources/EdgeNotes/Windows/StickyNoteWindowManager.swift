
import AppKit
import SwiftUI

// MARK: - Sticky Note Panel

private final class StickyNotePanel: NSPanel {

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - Window Manager

@MainActor
final class StickyNoteWindowManager: NSObject, NSWindowDelegate {

    private let viewModel: NotesViewModel

    private var windows: [UUID: StickyNotePanel] = [:]

    private let defaultWidth: CGFloat = 360
    private let defaultHeight: CGFloat = 340

    private let frameStoragePrefix = "StickyNoteWindowFrame."

    init(viewModel: NotesViewModel) {
        self.viewModel = viewModel
        super.init()
    }

    // MARK: - Open Note

    func open(noteID: UUID) {

        viewModel.selectedNoteID = noteID

        // Reuse an existing window if it is already open.
        if let existing = windows[noteID] {
            existing.orderFrontRegardless()
            existing.makeKey()
            return
        }

        // Restore the saved frame, or use the default position.
        let frame = restoredFrame(for: noteID) ?? initialFrame()

        let window = StickyNotePanel(
            contentRect: frame,
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        window.isFloatingPanel = true
        window.level = .floating
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.delegate = self

        window.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]

        window.contentView = NSHostingView(
            rootView: StickyNoteView(
                viewModel: viewModel,
                noteID: noteID,
                onClose: { [weak self] in
                    self?.close(noteID: noteID)
                }
            )
        )

        makeDraggable(window)

        windows[noteID] = window

        window.makeKeyAndOrderFront(nil)

        // Save the initial/restored frame as well.
        saveFrame(window.frame, for: noteID)
    }

    // MARK: - NSWindowDelegate

    func windowDidMove(_ notification: Notification) {

        guard
            let window = notification.object as? NSWindow,
            let noteID = windows.first(where: { $0.value === window })?.key
        else {
            return
        }

        saveFrame(window.frame, for: noteID)
    }

    func windowDidResize(_ notification: Notification) {

        guard
            let window = notification.object as? NSWindow,
            let noteID = windows.first(where: { $0.value === window })?.key
        else {
            return
        }

        saveFrame(window.frame, for: noteID)
    }

    // MARK: - Initial Window Position

    private func initialFrame() -> NSRect {

        let screen = NSScreen.main ?? NSScreen.screens.first

        guard let screen else {
            return NSRect(
                x: 200,
                y: 200,
                width: defaultWidth,
                height: defaultHeight
            )
        }

        let visible = screen.visibleFrame

        // Position note to the left of the edge deck.
        let x = max(
            visible.minX + 12,
            visible.maxX - 250 - defaultWidth - 16
        )

        let y = visible.midY - defaultHeight / 2

        return NSRect(
            x: x,
            y: y,
            width: defaultWidth,
            height: defaultHeight
        )
    }

    // MARK: - Restore Saved Frame

    private func restoredFrame(for noteID: UUID) -> NSRect? {

        let key = frameStorageKey(for: noteID)

        guard
            let savedString = UserDefaults.standard.string(forKey: key)
        else {
            return nil
        }

        let savedFrame = NSRectFromString(savedString)

        guard
            savedFrame.width >= 240,
            savedFrame.height >= 180,
            savedFrame.width.isFinite,
            savedFrame.height.isFinite,
            savedFrame.minX.isFinite,
            savedFrame.minY.isFinite
        else {
            return nil
        }

        return keepFrameVisible(savedFrame)
    }

    // MARK: - Save Frame

    private func saveFrame(_ frame: NSRect, for noteID: UUID) {

        let key = frameStorageKey(for: noteID)

        UserDefaults.standard.set(
            NSStringFromRect(frame),
            forKey: key
        )
    }

    // MARK: - Frame Storage Key

    private func frameStorageKey(for noteID: UUID) -> String {
        frameStoragePrefix + noteID.uuidString
    }

    // MARK: - Keep Window Visible

    private func keepFrameVisible(_ frame: NSRect) -> NSRect {

        let screens = NSScreen.screens

        guard !screens.isEmpty else {
            return frame
        }

        // Find a screen that contains part of the saved window.
        let screen = screens.first {
            $0.visibleFrame.intersects(frame)
        } ?? NSScreen.main ?? screens[0]

        let visible = screen.visibleFrame

        var adjusted = frame

        // Keep at least part of the window accessible.
        adjusted.origin.x = min(
            max(
                adjusted.origin.x,
                visible.minX - adjusted.width + 80
            ),
            visible.maxX - 80
        )

        adjusted.origin.y = min(
            max(
                adjusted.origin.y,
                visible.minY
            ),
            visible.maxY - 80
        )

        return adjusted
    }

    // MARK: - Close

    func close(noteID: UUID) {

        guard let window = windows.removeValue(forKey: noteID) else {
            return
        }

        // Save the final position before closing.
        saveFrame(window.frame, for: noteID)

        window.delegate = nil
        window.close()
    }
}

// MARK: - Window Dragging

private func makeDraggable(_ window: NSWindow) {

    window.isMovable = true
    window.isMovableByWindowBackground = true
}
