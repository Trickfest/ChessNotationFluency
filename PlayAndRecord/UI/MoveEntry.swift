import SwiftUI

/// Both input sources edit the same SAN buffer. Neither grades a practice
/// answer, predicts moves, or submits until the player asks.
struct MoveEntry: View {
    @Binding var input: SANInputState
    let title: String
    let enabled: Bool
    let submit: () -> Void
    @FocusState private var focused: Bool

    private var text: Binding<String> {
        Binding(get: { input.answer }, set: { newValue in
            if SANKeypadToken.acceptsPhysicalKeyboardEdit(from: input.answer, to: newValue) {
                input.replaceAnswer(with: newValue)
            }
        })
    }

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                #if os(iOS)
                MoveField(text: text, enabled: enabled, submit: submit)
                    .frame(height: 44)
                    .padding(.horizontal, 10)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
                #else
                TextField("Enter SAN", text: text)
                    .font(.title3.monospaced())
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .onSubmit(submit)
                    .onChange(of: enabled, initial: true) { _, value in focused = value }
                #endif
                Button("Delete", systemImage: "delete.left") { input.backspace() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
            keys([.king, .queen, .rook, .bishop, .knight, .capture, .check, .mate])
            keys([.fileA, .fileB, .fileC, .fileD, .fileE, .fileF, .fileG, .fileH])
            keys([.rank1, .rank2, .rank3, .rank4, .rank5, .rank6, .rank7, .rank8])
            keys([.castleKingSide, .castleQueenSide, .promoteToQueen, .promoteToRook,
                  .promoteToBishop, .promoteToKnight])
            HStack {
                Button("Clear") { input.clear() }.buttonStyle(.bordered)
                Button(action: submit) {
                    Text(title).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(input.answer.isEmpty)
                .accessibilityIdentifier("submit-move")
            }
            .controlSize(.large)
        }
        .disabled(!enabled)
    }

    private func keys(_ row: [SANKeypadToken]) -> some View {
        HStack(spacing: 3) {
            ForEach(row, id: \.self) { token in
                Button {
                    input.append(token)
                    focused = true
                } label: {
                    Text(token.rawValue)
                        .font(.body.monospaced().weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 1)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(.teal.opacity(0.15), in: RoundedRectangle(cornerRadius: 11))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .speechSpellsOutCharacters()
                .accessibilityIdentifier("san-key-" + token.rawValue)
            }
        }
    }
}

#if os(iOS)
/// Keep the notation keypad visible while accepting a Magic Keyboard.
private struct MoveField: UIViewRepresentable {
    @Binding var text: String
    let enabled: Bool
    let submit: () -> Void

    final class Coordinator: NSObject, UITextFieldDelegate {
        var field: MoveField
        init(_ field: MoveField) { self.field = field }

        @objc func changed(_ sender: UITextField) { field.text = sender.text ?? "" }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            if field.enabled { field.submit() }
            return false
        }

        func textField(_ field: UITextField, shouldChangeCharactersIn range: NSRange,
                       replacementString string: String) -> Bool {
            SANKeypadToken.acceptsPhysicalKeyboardText(string)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.placeholder = "Enter SAN"
        field.accessibilityLabel = "Move in chess notation"
        field.font = .monospacedSystemFont(ofSize: 20, weight: .medium)
        field.adjustsFontForContentSizeCategory = true
        field.inputView = UIView(frame: .zero)
        field.inputAssistantItem.leadingBarButtonGroups = []
        field.inputAssistantItem.trailingBarButtonGroups = []
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.smartDashesType = .no
        field.spellCheckingType = .no
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.field = self
        if field.text != text { field.text = text }
        field.isEnabled = enabled
        if enabled && !field.isFirstResponder {
            DispatchQueue.main.async { [weak field] in
                guard let field, field.window != nil, field.isEnabled else { return }
                field.becomeFirstResponder()
            }
        }
    }
}
#endif
