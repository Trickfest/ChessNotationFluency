#if os(iOS)
import ChessNotationFluencyCore
import SwiftUI
import UIKit

/// A SAN field for an attached iPhone or iPad hardware keyboard.
///
/// `UITextField` provides a reliable first-responder lifecycle when a keyboard
/// is already attached as the training view appears. Its empty `inputView`
/// deliberately prevents the system software keyboard from covering or
/// resizing the fixed training stage.
struct ExternalKeyboardSANField: UIViewRepresentable {
    @Binding var text: String
    let isEnabled: Bool
    let restrictsInputToKeypad: Bool
    let onSubmit: @MainActor () -> Void
    var prompt = "SAN answer"
    var identifier = "san-answer"

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> HardwareSANTextField {
        let field = HardwareSANTextField()
        field.delegate = context.coordinator
        field.addTarget(
            context.coordinator,
            action: #selector(Coordinator.textDidChange(_:)),
            for: .editingChanged
        )
        field.font = .monospacedSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .body).pointSize,
                                           weight: .semibold)
        field.adjustsFontForContentSizeCategory = true
        field.placeholder = prompt
        field.borderStyle = .none
        field.backgroundColor = .clear
        field.textColor = .label
        field.tintColor = .tintColor
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.smartDashesType = .no
        field.smartQuotesType = .no
        field.smartInsertDeleteType = .no
        field.keyboardType = .asciiCapable
        field.returnKeyType = .done
        field.clearButtonMode = .never
        field.accessibilityLabel = prompt
        field.accessibilityIdentifier = identifier
        field.accessibilityAttributedValue = SANAccessibility.attributedUIKitValue(text)
        field.inputView = UIView(frame: .zero)
        field.inputAssistantItem.leadingBarButtonGroups = []
        field.inputAssistantItem.trailingBarButtonGroups = []
        field.onAttachedToWindow = { [weak field] in
            field?.requestHardwareFocusIfNeeded()
        }
        return field
    }

    func updateUIView(_ field: HardwareSANTextField, context: Context) {
        context.coordinator.parent = self

        if field.text != text {
            field.text = text
        }
        field.accessibilityAttributedValue = SANAccessibility.attributedUIKitValue(text)

        field.shouldAcquireHardwareFocus = isEnabled
        if isEnabled {
            field.isEnabled = true
            field.requestHardwareFocusIfNeeded()
        } else if field.isFirstResponder {
            // UIKit resigns first responder even when setting isEnabled.
            // During a transition to review that can synchronously re-enter
            // SwiftUI's responder graph. The delegate already rejects input.
            DispatchQueue.main.async { [weak field] in
                guard let field, !field.shouldAcquireHardwareFocus, field.window != nil else { return }
                field.isEnabled = false
            }
        } else {
            field.isEnabled = false
        }
    }

    static func dismantleUIView(_ field: HardwareSANTextField, coordinator: Coordinator) {
        // UIKit clears focus on removal. Asking for the responder chain while
        // SwiftUI is destroying the scroll view can re-enter its view graph.
        field.shouldAcquireHardwareFocus = false
        field.onAttachedToWindow = nil
        field.delegate = nil
        field.removeTarget(coordinator, action: nil, for: .editingChanged)
    }

    @MainActor
    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: ExternalKeyboardSANField

        init(parent: ExternalKeyboardSANField) {
            self.parent = parent
        }

        @objc func textDidChange(_ field: UITextField) {
            let updatedText = field.text ?? ""
            guard updatedText != parent.text else { return }
            parent.text = updatedText
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            guard parent.isEnabled else { return false }
            parent.onSubmit()
            return false
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {
            parent.isEnabled
                && (!parent.restrictsInputToKeypad || SANKeypadToken.acceptsPhysicalKeyboardText(string))
        }
    }
}

@MainActor
final class HardwareSANTextField: UITextField {
    var shouldAcquireHardwareFocus = false
    var onAttachedToWindow: (() -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        onAttachedToWindow?()
    }

    func requestHardwareFocusIfNeeded() {
        guard shouldAcquireHardwareFocus, window != nil, !isFirstResponder else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.shouldAcquireHardwareFocus,
                  self.window != nil,
                  !self.isFirstResponder
            else { return }
            self.becomeFirstResponder()
        }
    }
}
#endif
