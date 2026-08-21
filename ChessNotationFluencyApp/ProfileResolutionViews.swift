import SwiftUI

struct ProfileResolvingView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 26) {
                        Spacer(minLength: 36)

                        ProgressView()
                            .controlSize(.large)
                            .accessibilityLabel("Preparing Fluency Profile")
                            .accessibilityIdentifier("profile-loading-indicator")

                        VStack(spacing: 9) {
                            Text("Preparing your Fluency Profile")
                                .font(.largeTitle.bold())
                                .multilineTextAlignment(.center)
                                .accessibilityAddTraits(.isHeader)

                            Text("The app is opening your private practice history and checking iCloud availability.")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Label("One profile, managed automatically", systemImage: "person.crop.circle.badge.checkmark")
                            .font(.headline)
                            .foregroundStyle(.tint)

                        if model.isUsingDesignFixtures {
                            Text("This is a loading-state design fixture. It does not open local or iCloud storage.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }

                        Spacer(minLength: 36)
                    }
                    .frame(maxWidth: 560)
                    .padding(FluencyDesign.pagePadding)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    FixtureBadge(action: model.showDesignBrowser)
                }
            }
        }
        .accessibilityIdentifier("profile-resolving-root")
    }
}

struct ProfileUnavailableView: View {
    @Bindable var model: FluencyPrototypeModel

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 24) {
                        Spacer(minLength: 20)

                        Image(systemName: "exclamationmark.icloud.fill")
                            .font(.system(size: 50, weight: .medium))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.orange)
                            .accessibilityHidden(true)

                        VStack(spacing: 9) {
                            Text("Your Fluency Profile isn’t available yet")
                                .font(.largeTitle.bold())
                                .multilineTextAlignment(.center)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("profile-error-title")

                            Text("iCloud is enabled, but the app could not confirm a usable profile copy. Check your connection and try again.")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Button {
                            if model.isUsingDesignFixtures {
                                model.useFixtureProfile()
                            } else {
                                model.retryProfileResolution()
                            }
                        } label: {
                            PrimaryActionLabel("Retry", symbol: "arrow.clockwise")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .accessibilityHint("Retries the automatic profile check")
                        .accessibilityIdentifier("profile-retry")

                        warning

                        if model.isUsingDesignFixtures {
                            Text("This recovery action changes the design fixture only.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 20)
                    }
                    .frame(maxWidth: 620)
                    .padding(FluencyDesign.pagePadding)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    FixtureBadge(action: model.showDesignBrowser)
                }
            }
        }
        .accessibilityIdentifier("profile-unavailable-root")
    }

    private var warning: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.shield.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            Text("No replacement local profile was created, so retrying cannot split your practice history.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
        .overlay {
            RoundedRectangle(cornerRadius: 13)
                .stroke(.orange.opacity(0.7), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("profile-history-warning")
    }
}
