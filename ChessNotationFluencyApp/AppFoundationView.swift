import ChessCore
import ChessUI
import SwiftUI

struct AppFoundationView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "character.book.closed")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            Text("Chess Notation Fluency")
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("app-title")

            Text("Application foundation ready")
                .font(.headline)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("app-status")

            Text("Interface design begins in the next phase.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
