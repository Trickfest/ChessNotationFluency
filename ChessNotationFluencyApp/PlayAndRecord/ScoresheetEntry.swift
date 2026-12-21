import ChessNotationFluencyCore
import SwiftUI

extension EnvironmentValues {
    @Entry var scoresheetKeyboardAvailable = false
}

/// Both the app keypad and a physical keyboard edit the same SAN buffer.
/// Corrections use a separate buffer so reviewing never edits the live draft.
struct ScoresheetEntry: View {
    @Binding var input: SANInputState
    let title: String
    let enabled: Bool
    let layout: TrainingSANKeypadLayout
    let submit: () -> Void

    @Environment(\.scoresheetKeyboardAvailable) private var hasKeyboard
    @AppStorage(AppDisplayPreferenceKeys.scoresheetKeypadHidden) private var keypadHidden = false
    @FocusState private var focused: Bool

    private var canSubmit: Bool { enabled && !input.answer.isEmpty }
    // Disconnecting a keyboard must restore touch entry without forgetting
    // the user's preference for the next time they attach one.
    private var showKeypad: Bool { !hasKeyboard || !keypadHidden }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                field
                    .frame(maxWidth: .infinity, minHeight: 44)
                if hasKeyboard {
                    Button {
                        keypadHidden.toggle()
                        focused = true
                    } label: {
                        Label(showKeypad ? "Hide Keypad" : "Show Keypad",
                              systemImage: showKeypad ? "keyboard.chevron.compact.down" : "keyboard")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 36, minHeight: 34)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("game-keypad-toggle")
                }
            }

            if showKeypad {
                FixedSANResponseKeypad(
                    onAppend: { text in
                        guard let token = SANKeypadToken(rawValue: text) else { return }
                        input.append(token)
                        focused = true
                    },
                    onDelete: { input.backspace(); focused = true },
                    onClear: { input.clear(); focused = true },
                    primaryTitle: title,
                    primarySystemImage: "arrow.right",
                    areEditingKeysDisabled: !enabled,
                    isPrimaryDisabled: !canSubmit,
                    primaryTint: FluencyDesign.prominentActionTint,
                    onPrimaryAction: submitIfReady,
                    layout: layout,
                    isGameMove: true
                )
            } else {
                Button(action: submitIfReady) {
                    Label(title, systemImage: "return")
                        .frame(maxWidth: .infinity)
                }
                .fluencyProminentButtonStyle()
                .disabled(!canSubmit)
                .accessibilityIdentifier("game-submit")
            }
        }
    }

    private func submitIfReady() {
        guard canSubmit else { return }
        submit()
    }

    private var text: Binding<String> {
        Binding(get: { input.answer }, set: { updated in
            guard enabled, !showKeypad || SANKeypadToken.acceptsPhysicalKeyboardEdit(
                from: input.answer, to: updated
            ) else { return }
            input.replaceAnswer(with: updated)
        })
    }

    @ViewBuilder private var field: some View {
        #if os(iOS)
        Group {
            if hasKeyboard {
                ExternalKeyboardSANField(
                    text: text, isEnabled: enabled, restrictsInputToKeypad: showKeypad,
                    onSubmit: submitIfReady, prompt: "SAN move", identifier: "game-san"
                )
                .frame(height: 44)
            } else {
                Text(input.answer.isEmpty ? "SAN move" : input.answer)
                    .font(.system(.title3, design: .monospaced, weight: .semibold))
                    .foregroundStyle(input.answer.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
                    .truncationMode(.head)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .accessibilityLabel("SAN move")
                    .accessibilityValue(SANAccessibility.notation(input.answer))
                    .accessibilityIdentifier("game-san")
            }
        }
        .padding(.horizontal, 12)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 11))
        .overlay { RoundedRectangle(cornerRadius: 11).stroke(.separator, lineWidth: 1) }
        #else
        TextField("SAN move", text: text)
            .textFieldStyle(.roundedBorder)
            .font(.title2.monospaced())
            .controlSize(.large)
            .autocorrectionDisabled()
            .disabled(!enabled)
            .focused($focused)
            .onSubmit(submitIfReady)
            .onChange(of: enabled, initial: true) { _, value in focused = value }
            .accessibilityLabel("SAN move")
            .accessibilityValue(SANAccessibility.notation(input.answer))
            .accessibilityIdentifier("game-san")
        #endif
    }
}
