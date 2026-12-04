import SwiftUI
import AppKit

@MainActor
final class AppSettings: ObservableObject {

    @AppStorage("showDockIcon")
    var showDockIcon = true {
        didSet {
            NSApp.setActivationPolicy(
                showDockIcon ? .regular : .accessory
            )
        }
    }

    func applySettings() {
        NSApp.setActivationPolicy(
            showDockIcon ? .regular : .accessory
        )
    }
}
