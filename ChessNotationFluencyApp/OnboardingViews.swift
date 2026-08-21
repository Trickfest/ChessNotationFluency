import SwiftUI

struct PrototypeOnboardingView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        NavigationStack {
            welcome
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    FixtureBadge(action: model.showDesignBrowser)
                }
            }
        }
        .accessibilityIdentifier("onboarding-root")
    }

    private var welcome: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 30)

            Image(systemName: "text.book.closed.fill")
                .font(.system(size: 58, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            VStack(spacing: 13) {
                Text("Chess Notation Fluency")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("app-title")

                Text("Read, record, and play Standard Algebraic Notation through the rhythm of real games.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 560)
            }
            .padding(.top, 22)

            Spacer(minLength: 34)

            Button {
                model.completeOnboarding()
            } label: {
                PrimaryActionLabel("Start Practicing", symbol: "arrow.right")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: 520)
            .accessibilityIdentifier("onboarding-continue")

            Text("Your private Fluency Profile is ready. The app uses iCloud automatically when it is available and keeps working offline with a downloaded copy.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 14)
        }
        .padding(FluencyDesign.pagePadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

}
