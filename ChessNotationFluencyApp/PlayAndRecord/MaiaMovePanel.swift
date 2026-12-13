import SwiftUI

struct MaiaMovePanel: View {
    let model: PlayController
    let game: GameSheet
    let spacing: CGFloat

    var body: some View {
        VStack(spacing: spacing) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Maia · \(game.settings.maia.rating.formatted(.number.grouping(.never)))")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.primary.opacity(0.72))
                    if let reply = game.latestReply {
                        SANAccessibility.notation(reply.san)
                            .font(.system(.largeTitle, design: .monospaced, weight: .bold))
                            .accessibilityLabel(SANAccessibility.phrase(prefix: "Maia played ", san: reply.san))
                            .accessibilityIdentifier("game-reply")
                    } else {
                        Text(game.mode == .white ? "You play White" : "You play Black")
                            .font(.title2.bold())
                    }
                }
                Spacer(minLength: 0)
                if model.thinking {
                    ProgressView().accessibilityLabel("Maia is thinking")
                } else if game.latestReply != nil {
                    Button(action: model.repeatReply) {
                        Label("Repeat Maia’s move", systemImage: "speaker.wave.2.fill")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 28, minHeight: 32)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("game-repeat")
                }
            }
            if let error = model.opponentError {
                FeedbackBanner(kind: .error, title: "Waiting for a reply", message: error)
                Button("Retry Maia", action: model.requestReply)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("game-retry")
            }
            if !game.finished && game.settings.score != .off {
                Divider()
                HStack {
                    Text("Stockfish").foregroundStyle(Color.primary.opacity(0.72))
                    Spacer(minLength: 4)
                    if model.evaluating {
                        ProgressView().accessibilityLabel("Evaluating the position")
                    } else if let score = model.score {
                        Text(score)
                            .monospacedDigit()
                            .fontWeight(.semibold)
                            .accessibilityIdentifier("game-score")
                    }
                    if model.scoreError != nil || (game.settings.score == .onRequest && model.score == nil) {
                        Button(model.scoreError == nil ? "Evaluate" : "Retry", action: model.evaluate)
                            .buttonStyle(.bordered)
                            .disabled(model.evaluating)
                            .accessibilityIdentifier("game-evaluate")
                    }
                }
                .font(.subheadline)
                if let error = model.scoreError {
                    Text(error).font(.callout).foregroundStyle(Color.primary.opacity(0.72))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, spacing + 2)
        .background(FluencyDesign.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: FluencyDesign.compactRadius))
    }
}
