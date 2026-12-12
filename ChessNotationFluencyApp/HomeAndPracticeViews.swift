import ChessNotationFluencyCore
import SwiftUI

struct HomeView: View {
    @Bindable var model: FluencyAppModel
    private let buildIdentity = ApplicationBuildIdentity.current

    private var startPracticeTint: Color {
        #if os(macOS)
        if model.isPracticeStartBlockedByStorage {
            return .gray
        }
        #endif
        return FluencyDesign.prominentActionTint
    }

    private var liveRhythmMetrics: [FluencyMetricValue] {
        let statistics = model.activeProfile.statistics
        let firstTry = statistics.completedExerciseCount > 0
            ? Int((Double(statistics.firstTryCount) / Double(statistics.completedExerciseCount) * 100).rounded())
            : 0
        let median = statistics.medianResponseTimeSeconds
            .map { String(format: "%.1fs", $0) }
            ?? "—"
        return [
            FluencyMetricValue("\(firstTry)%", label: "First try"),
            FluencyMetricValue(median, label: "Median"),
            FluencyMetricValue("\(statistics.completedExerciseCount)", label: "Exercises"),
        ]
    }

    private var lastPracticeDescription: String? {
        guard let session = model.activeProfile.recentSessions.max(by: { $0.completedAt < $1.completedAt }) else {
            return nil
        }
        let mode = switch session.configuration.mode {
        case .mixed: "Mixed"
        case .boardToSAN: "Watch & Write"
        case .sanToBoard: "Read & Play"
        }
        let side = session.configuration.perspective == .white ? "White" : "Black"
        return "\(mode) · \(side)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FluencyDesign.sectionSpacing) {
                #if DEBUG
                if let development = buildIdentity.development {
                    Text("Built \(development.compactDescription)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityLabel(
                            "Development build \(development.fullDescription)"
                        )
                        .accessibilityIdentifier("home-development-build")
                }
                #endif

                FluencyPageHeader(
                    eyebrow: "Welcome!",
                    title: "Practice notation with real games.",
                    detail: ""
                )

                Button {
                    model.startRememberedPractice()
                } label: {
                    PrimaryActionLabel(
                        model.isPracticeStartBlockedByStorage ? "Preparing Practice…" : "Start Practice",
                        subtitle: model.rememberedPracticeSummary,
                        symbol: "play.fill"
                    )
                }
                .fluencyProminentButtonStyle(tint: startPracticeTint)
                .controlSize(.large)
                .disabled(model.isPracticeStartBlockedByStorage)
                .accessibilityIdentifier("quick-practice")

                Button {
                    model.configurePractice()
                } label: {
                    Label("Customize Practice", systemImage: "slider.horizontal.3")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .foregroundStyle(.primary)
                .controlSize(.large)
                .accessibilityIdentifier("customize-practice")

                Button(action: model.openPlayAndRecord) {
                    HStack(spacing: 14) {
                        Image(systemName: "square.and.pencil")
                            .font(.title2)
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Play & Record")
                                .font(.headline)
                            Text("Play against Maia or record a game with a friend.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(18)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: FluencyDesign.compactRadius))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!model.canOpenPlayAndRecord)
                .accessibilityIdentifier("home-play-and-record")

                if model.isUsingDesignFixtures {
                    FluencySection("Your recent rhythm") {
                        AdaptiveMetricRow(metrics: [
                            FluencyMetricValue("86%", label: "First try"),
                            FluencyMetricValue("4.8s", label: "Median"),
                            FluencyMetricValue("12", label: "Moves today"),
                        ])

                        Divider()

                        HStack {
                            Label("Last practiced", systemImage: "clock")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("Watch & Write · White")
                                .font(.subheadline.weight(.medium))
                        }
                        .font(.subheadline)
                    }

                    Text("Sample statistics for design review")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    if model.activeProfile.hasPracticeHistory {
                        FluencySection("Your recent rhythm") {
                            AdaptiveMetricRow(metrics: liveRhythmMetrics)

                            if let lastPracticeDescription {
                                Divider()

                                HStack {
                                    Label("Last practiced", systemImage: "clock")
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(lastPracticeDescription)
                                        .font(.subheadline.weight(.medium))
                                }
                                .font(.subheadline)
                            }
                        }
                        .accessibilityIdentifier("home-profile-trends")
                    } else {
                        FluencySection("Ready for practice") {
                            Label(
                                "\(model.includedCatalogGameCount) included games are available offline.",
                                systemImage: "books.vertical"
                            )
                            .font(.headline)

                            Text("Complete a practice session to begin building your saved history and long-term statistics.")
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .accessibilityIdentifier("home-catalog-summary")
                    }
                }
            }
            .frame(maxWidth: FluencyDesign.contentWidth)
            .padding(FluencyDesign.pagePadding)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Home")
        .accessibilityIdentifier("home-root")
    }
}

struct PracticeConfigurationView: View {
    @Bindable var model: FluencyAppModel
    let fixedCatalogGame: TrainingCatalogGame?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        model: FluencyAppModel,
        fixedCatalogGame: TrainingCatalogGame? = nil
    ) {
        self.model = model
        self.fixedCatalogGame = fixedCatalogGame
    }

    var body: some View {
        adaptivePracticeContent
        .navigationTitle("Practice")
        .accessibilityIdentifier("practice-root")
    }

    @ViewBuilder
    private var adaptivePracticeContent: some View {
        #if os(iOS)
        GeometryReader { geometry in
            ViewThatFits(in: .vertical) {
                practiceContent(
                    sectionSpacing: FluencyDesign.sectionSpacing,
                    verticalPadding: FluencyDesign.pagePadding,
                    compactVertically: false
                )

                practiceContent(
                    sectionSpacing: 8,
                    verticalPadding: 8,
                    compactVertically: true
                )

                ScrollView {
                    practiceContent(
                        sectionSpacing: FluencyDesign.sectionSpacing,
                        verticalPadding: FluencyDesign.pagePadding,
                        compactVertically: false
                    )
                }
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height,
                alignment: .top
            )
        }
        #else
        ScrollView {
            practiceContent(
                sectionSpacing: FluencyDesign.sectionSpacing,
                verticalPadding: FluencyDesign.pagePadding,
                compactVertically: false
            )
        }
        #endif
    }

    private func practiceContent(
        sectionSpacing: CGFloat,
        verticalPadding: CGFloat,
        compactVertically: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: sectionSpacing) {
            FluencyPageHeader(
                eyebrow: "Practice",
                title: "Choose how you want to think.",
                detail: compactVertically ? "" : "Your choices become the setup shown on Home."
            )

            if let fixedCatalogGame {
                FluencySection("Selected game") {
                    Label {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(fixedCatalogGame.gameNumberLabel)
                                .font(.headline)
                            Text(fixedCatalogGame.opening)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                    } icon: {
                        Image(systemName: "checkerboard.rectangle")
                            .foregroundStyle(.tint)
                    }

                    Text("This practice session will use only this game.")
                        .font(.footnote)
                        .foregroundStyle(.primary)
                }
                .accessibilityIdentifier("selected-practice-game")
            }

            if model.isPracticeUnavailable {
                FeedbackBanner(
                    kind: .error,
                    title: "Practice is unavailable",
                    message: "The selected Fluency Profile must be available before a session can begin. Your choices remain visible below for layout review."
                )
                .accessibilityIdentifier("practice-unavailable")
            }

            Group {
                FluencySection("Direction") {
                    directionChoices
                }

                FluencySection("Perspective") {
                    perspectivePicker
                }

                if model.direction != .sanToBoard {
                    FluencySection("Answer") {
                        answerPicker
                    }
                }

                FluencySection("Starting phase") {
                    if model.practiceLength == .fullGame {
                        Label(
                            "Full Game always begins at the initial position.",
                            systemImage: "flag.checkered"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    } else {
                        phasePicker
                    }
                }

                FluencySection("Length") {
                    lengthPicker
                    if !compactVertically {
                        Text("One round follows a White move and Black move when both exist in the source game.")
                            .font(.footnote)
                            .foregroundStyle(.primary)
                    }
                }
            }
            .disabled(model.isPracticeUnavailable)
            .opacity(model.isPracticeUnavailable ? 0.58 : 1)

            if !compactVertically {
                #if DEBUG
                if model.isUsingDesignFixtures {
                    Label {
                        Text("These controls open representative design fixtures for each practice mode. They do not yet select source games, sequence moves, or evaluate answers.")
                    } icon: {
                        Image(systemName: "paintbrush.pointed")
                    }
                    .font(.footnote)
                    .foregroundStyle(.primary)
                } else {
                    Label {
                        Text("A validated real game and phase checkpoint will be selected from the included offline catalog.")
                    } icon: {
                        Image(systemName: "checkmark.seal")
                    }
                    .font(.footnote)
                    .foregroundStyle(.primary)
                }
                #else
                Label {
                    Text("A validated real game and phase checkpoint will be selected from the included offline catalog.")
                } icon: {
                    Image(systemName: "checkmark.seal")
                }
                .font(.footnote)
                .foregroundStyle(.primary)
                #endif
            }

            Button {
                if let fixedCatalogGame {
                    model.startPractice(with: fixedCatalogGame)
                } else {
                    model.startPractice()
                }
            } label: {
                PrimaryActionLabel("Start Practice", subtitle: model.practiceSummary, symbol: "play.fill")
            }
            .fluencyProminentButtonStyle()
            .controlSize(.large)
            .disabled(model.isPracticeUnavailable)
            .accessibilityIdentifier("start-practice")
        }
        .frame(maxWidth: FluencyDesign.practiceContentWidth)
        .padding(.horizontal, FluencyDesign.pagePadding)
        .padding(.vertical, verticalPadding)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var directionChoices: some View {
        #if os(iOS)
        if !dynamicTypeSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(PracticeDirection.allCases) { direction in
                        directionChoice(direction)
                            .frame(width: 300)
                    }
                }

                stackedDirectionChoices
            }
        } else {
            stackedDirectionChoices
        }
        #else
        stackedDirectionChoices
        #endif
    }

    private var stackedDirectionChoices: some View {
        VStack(spacing: 10) {
            ForEach(PracticeDirection.allCases) { direction in
                directionChoice(direction)
            }
        }
    }

    private func directionChoice(_ direction: PracticeDirection) -> some View {
        DirectionChoice(
            direction: direction,
            isSelected: model.direction == direction
        ) {
            model.updatePracticeDirection(direction)
        }
    }

    @ViewBuilder
    private var perspectivePicker: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Perspective", selection: practicePerspectiveBinding) {
                ForEach(PracticePerspective.allCases) { perspective in
                    Text(perspective.rawValue).tag(perspective)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel("Perspective")
        } else {
            Picker("Perspective", selection: practicePerspectiveBinding) {
                ForEach(PracticePerspective.allCases) { perspective in
                    Text(perspective.rawValue).tag(perspective)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Perspective")
        }
    }

    @ViewBuilder
    private var answerPicker: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Answer method", selection: practiceAnswerMethodBinding) {
                ForEach(PracticeAnswerMethod.allCases) { method in
                    Text(method.rawValue).tag(method)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel("Answer method")
            .accessibilityIdentifier("answer-method")
        } else {
            Picker("Answer method", selection: practiceAnswerMethodBinding) {
                ForEach(PracticeAnswerMethod.allCases) { method in
                    Text(method.rawValue).tag(method)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Answer method")
            .accessibilityIdentifier("answer-method")
        }
    }

    @ViewBuilder
    private var phasePicker: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Starting phase", selection: practicePhaseBinding) {
                ForEach(PracticePhase.allCases) { phase in
                    Text(phase.rawValue).tag(phase)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel("Starting phase")
        } else {
            Picker("Starting phase", selection: practicePhaseBinding) {
                ForEach(PracticePhase.allCases) { phase in
                    Text(phase.rawValue).tag(phase)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Starting phase")
        }
    }

    @ViewBuilder
    private var lengthPicker: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Session length", selection: practiceLengthBinding) {
                ForEach(PracticeLength.allCases) { length in
                    Text(length.rawValue).tag(length)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel("Session length")
        } else {
            Picker("Session length", selection: practiceLengthBinding) {
                ForEach(PracticeLength.allCases) { length in
                    Text(length.rawValue).tag(length)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel("Session length")
        }
    }

    private var practicePerspectiveBinding: Binding<PracticePerspective> {
        Binding(
            get: { model.perspective },
            set: { model.updatePracticePerspective($0) }
        )
    }

    private var practiceAnswerMethodBinding: Binding<PracticeAnswerMethod> {
        Binding(
            get: { model.answerMethod },
            set: { model.updatePracticeAnswerMethod($0) }
        )
    }

    private var practicePhaseBinding: Binding<PracticePhase> {
        Binding(
            get: { model.phase },
            set: { model.updatePracticePhase($0) }
        )
    }

    private var practiceLengthBinding: Binding<PracticeLength> {
        Binding(
            get: { model.practiceLength },
            set: { model.updatePracticeLength($0) }
        )
    }
}

private struct DirectionChoice: View {
    let direction: PracticeDirection
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: direction.symbol)
                    .font(.title3)
                    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .frame(width: 34, height: 24)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(direction.rawValue)
                        .font(.headline)
                    Text(direction.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .frame(width: 24, height: 24)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .padding(14)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(direction.rawValue)
        .accessibilityValue(direction.subtitle)
        .accessibilityHint("Selects this practice direction")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(direction.accessibilityIdentifier)
    }
}
