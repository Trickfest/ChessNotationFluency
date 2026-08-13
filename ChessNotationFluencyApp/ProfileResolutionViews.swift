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
                            .accessibilityLabel("Opening Fluency Profile")
                            .accessibilityIdentifier("profile-loading-indicator")

                        VStack(spacing: 9) {
                            Text("Opening your Fluency Profile")
                                .font(.largeTitle.bold())
                                .multilineTextAlignment(.center)
                                .accessibilityAddTraits(.isHeader)

                            Text("Your practice history will appear as soon as the selected profile is ready.")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        selectedProfileCard

                        Text("This is a loading-state design fixture. It does not open a file or contact iCloud.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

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

    private var selectedProfileCard: some View {
        FluencySection("Selected profile") {
            LabeledContent("Name", value: "Mark’s Fluency Profile")
            Divider()
            LabeledContent("Location", value: "iCloud Drive")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Selected profile, Mark’s Fluency Profile, location iCloud Drive")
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
                            Text("Your Fluency Profile isn’t available")
                                .font(.largeTitle.bold())
                                .multilineTextAlignment(.center)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("profile-error-title")

                            Text("Chess Notation Fluency could not open the profile you selected. Your practice history remains with that profile.")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        selectedProfileCard

                        VStack(spacing: 10) {
                            Button {
                                model.useFixtureProfile()
                            } label: {
                                PrimaryActionLabel("Retry", symbol: "arrow.clockwise")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .accessibilityHint("Retries opening the selected profile")
                            .accessibilityIdentifier("profile-retry")

                            Button {
                                model.applyDesignScenario(.profileChoice)
                            } label: {
                                Label("Choose Existing Profile…", systemImage: "doc.badge.ellipsis")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                            .accessibilityIdentifier("profile-choose-existing")

                            Button {
                                model.applyDesignScenario(.profileChoice)
                            } label: {
                                Label("Choose Different Storage…", systemImage: "internaldrive")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                            .accessibilityIdentifier("profile-choose-storage")
                        }

                        warning

                        Text("These recovery actions change design fixtures only. No profile is opened, created, or moved.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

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

    private var selectedProfileCard: some View {
        FluencySection("Expected profile") {
            LabeledContent("Name", value: "Mark’s Fluency Profile")
            Divider()
            LabeledContent("Location", value: "iCloud Drive")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Expected profile, Mark’s Fluency Profile, location iCloud Drive")
    }

    private var warning: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            Text("Choosing On This Device would create a separate device-local history unless you move the existing profile later. The app will never create a replacement local profile silently.")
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
