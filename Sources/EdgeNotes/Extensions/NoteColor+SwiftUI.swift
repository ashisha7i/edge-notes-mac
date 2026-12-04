import SwiftUI

extension NoteColor {

    var swiftUIColor: Color {
        switch self {

        case .yellow:
            return Color(
                red: 1.00,
                green: 0.94,
                blue: 0.72
            )

        case .blue:
            return Color(
                red: 0.80,
                green: 0.90,
                blue: 1.00
            )

        case .green:
            return Color(
                red: 0.82,
                green: 0.94,
                blue: 0.80
            )

        case .pink:
            return Color(
                red: 1.00,
                green: 0.85,
                blue: 0.90
            )

        case .purple:
            return Color(
                red: 0.90,
                green: 0.84,
                blue: 1.00
            )
        }
    }
}
