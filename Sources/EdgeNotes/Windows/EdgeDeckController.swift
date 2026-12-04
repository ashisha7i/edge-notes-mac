
import AppKit
import SwiftUI

private final class EdgeDockPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class EdgeDeckController: ObservableObject {

    @Published private(set) var isExpanded = false
    @Published private(set) var isPinned = false

    private let viewModel: NotesViewModel
    private let noteWindowManager: StickyNoteWindowManager

    private var panel: EdgeDockPanel?
    private var pointerInside = false
    private var collapseWorkItem: DispatchWorkItem?

    private let collapsedWidth: CGFloat = 14
    private let collapsedHeight: CGFloat = 92

    private let expandedWidth: CGFloat = 250
    private let maximumExpandedHeight: CGFloat = 520

    init(
        viewModel: NotesViewModel,
        noteWindowManager: StickyNoteWindowManager
    ) {
        self.viewModel = viewModel
        self.noteWindowManager = noteWindowManager
    }

    // MARK: - Launch

    func show() {

        guard panel == nil else {
            panel?.orderFrontRegardless()
            return
        }

        let newPanel = EdgeDockPanel(
            contentRect: panelFrame(expanded: false),
            styleMask: [
                .borderless,
                .nonactivatingPanel
            ],
            backing: .buffered,
            defer: false
        )

        newPanel.isFloatingPanel = true
        newPanel.level = .floating
        newPanel.hidesOnDeactivate = false
        newPanel.becomesKeyOnlyIfNeeded = true

        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = true

        newPanel.acceptsMouseMovedEvents = true

        newPanel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]

        newPanel.contentView = NSHostingView(
            rootView: EdgeDeckView(
                viewModel: viewModel,
                controller: self,
                noteWindowManager: noteWindowManager
            )
        )

        panel = newPanel

        newPanel.orderFrontRegardless()
    }

    // MARK: - Screen positioning

    private func panelFrame(expanded: Bool) -> NSRect {

        let screen = NSScreen.main ?? NSScreen.screens.first

        guard let screen else {
            return NSRect(x: 0, y: 100, width: 14, height: 92)
        }

        let visible = screen.visibleFrame

        let width = expanded
            ? expandedWidth
            : collapsedWidth

        let calculatedHeight: CGFloat = min(
            maximumExpandedHeight,
            max(
                150,
                CGFloat(viewModel.visibleNotes.count) * 58 + 78
            )
        )

        let height = expanded
            ? min(calculatedHeight, visible.height)
            : min(collapsedHeight, visible.height)

        let x = visible.maxX - width
        let y = visible.midY - height / 2

        return NSRect(
            x: x,
            y: y,
            width: width,
            height: height
        )
    }

    private func resizePanel() {

        guard let panel else { return }

        panel.setFrame(
            panelFrame(expanded: isExpanded),
            display: true,
            animate: true
        )
    }

    func refreshFrame() {

        guard isExpanded else { return }

        resizePanel()
    }

    // MARK: - Hover

    func pointerChanged(_ hovering: Bool) {

        pointerInside = hovering

        if hovering {

            collapseWorkItem?.cancel()
            collapseWorkItem = nil

            setExpanded(true)

        } else {

            scheduleCollapse()
        }
    }

    private func scheduleCollapse() {

        collapseWorkItem?.cancel()

        guard !isPinned else { return }

        let work = DispatchWorkItem { [weak self] in

            guard let self else { return }

            guard !self.pointerInside else { return }

            guard !self.isPinned else { return }

            self.setExpanded(false)
        }

        collapseWorkItem = work

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.45,
            execute: work
        )
    }

    // MARK: - Expand / Collapse

    func setExpanded(_ expanded: Bool) {

        guard isExpanded != expanded else { return }

        isExpanded = expanded

        resizePanel()
    }

    // MARK: - Pin

    func togglePinned() {

        isPinned.toggle()

        if isPinned {

            collapseWorkItem?.cancel()

            setExpanded(true)

        } else if !pointerInside {

            scheduleCollapse()
        }
    }
}
