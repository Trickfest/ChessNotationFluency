import SwiftUI

struct PrototypeOnboardingView: View {
    @Bindable var model: FluencyPrototypeModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.designPreviewReduceMotion) private var previewReduceMotion

    var body: some View {
        NavigationStack {
            Group {
                if model.profileGateState == .welcome {
                    welcome
                } else {
                    profileChoice
                }
            }
            .animation(reduceMotion || previewReduceMotion ? nil : .smooth, value: model.profileGateState)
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
                model.profileGateState = .choice
            } label: {
                PrimaryActionLabel("Choose a Fluency Profile", symbol: "arrow.right")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: 520)
            .accessibilityIdentifier("onboarding-continue")

            Text("No account, engine, or online connection is required for practice.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 14)
        }
        .padding(FluencyDesign.pagePadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var profileChoice: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                FluencyPageHeader(
                    eyebrow: "One profile",
                    title: "Where should your practice history live?",
                    detail: "Choose a location for a new profile, or open the same profile you already use on another device."
                )

                FluencySection("Open an existing profile") {
                    Button {
                        model.useFixtureProfile()
                    } label: {
                        ProfileChoiceLabel(
                            title: "Open Existing Profile…",
                            detail: "Choose a Chess Notation Fluency profile from Files or Finder.",
                            symbol: "doc.badge.ellipsis"
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile-open-existing")
                }

                FluencySection("Create a new profile") {
                    VStack(spacing: 0) {
                        Button {
                            model.useFixtureProfile()
                        } label: {
                            ProfileChoiceLabel(
                                title: "iCloud Drive",
                                detail: "Share one practice history across your iPhone, iPad, and Mac.",
                                symbol: "icloud"
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("profile-create-icloud")

                        Divider().padding(.leading, 52)

                        Button {
                            model.useFixtureProfile()
                        } label: {
                            ProfileChoiceLabel(
                                title: "On This Device",
                                detail: "Keep this profile and its history only on this device.",
                                symbol: "internaldrive"
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("profile-create-local")
                    }
                }

                Text("For this design preview, each choice opens the same sample profile. No file is created or selected.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            .frame(maxWidth: 680)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Fluency Profile")
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button("Back", systemImage: "chevron.left") {
                    model.profileGateState = .welcome
                }
            }
        }
    }
}

private struct ProfileChoiceLabel: View {
    let title: String
    let detail: String
    let symbol: String

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
        .padding(.vertical, 10)
    }
}
