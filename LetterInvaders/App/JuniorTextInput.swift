import SwiftUI
import UIKit

/// Both hardware keys and on-screen buttons edit the same native text field.
/// Cursor placement, selection, delete and paste retain standard iPad behaviour.
@MainActor final class JuniorInputController: ObservableObject {
    weak var field: UITextField?
    func insert(_ text: String) { field?.becomeFirstResponder(); field?.insertText(text) }
    func delete() { field?.becomeFirstResponder(); field?.deleteBackward() }
}

struct JuniorAnswerField: UIViewRepresentable {
    @Binding var text: String
    var subject: JuniorSubject
    var active: Bool
    var editable: Bool
    var onSubmit: () -> Void
    let controller: JuniorInputController

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.inputView = UIView(frame: .zero)
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.autocapitalizationType = .none
        field.textContentType = .none
        field.returnKeyType = .go
        field.font = .systemFont(ofSize: 32, weight: .bold)
        field.textColor = .white
        field.tintColor = UIColor(JuniorPalette.mint)
        field.textAlignment = .center
        field.accessibilityIdentifier = "juniorAnswer"
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        field.inputAssistantItem.leadingBarButtonGroups = []
        field.inputAssistantItem.trailingBarButtonGroups = []
        controller.field = field
        return field
    }
    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        controller.field = field
        if field.text != text { field.text = text }
        field.accessibilityLabel = subject == .spelling ? "Your spelling" : "Your number answer"
        field.attributedPlaceholder = NSAttributedString(string: subject == .spelling ? "Type the word" : "Your answer", attributes: [.foregroundColor: UIColor.lightGray])
        field.isEnabled = active
        if active && !field.isFirstResponder {
            DispatchQueue.main.async { if field.isEnabled && field.window != nil { field.becomeFirstResponder() } }
        } else if !active && field.isFirstResponder { field.resignFirstResponder() }
    }
    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: JuniorAnswerField
        init(_ parent: JuniorAnswerField) { self.parent = parent }
        @objc func changed(_ field: UITextField) { parent.text = (field.text ?? "").lowercased() }
        func textFieldShouldReturn(_ textField: UITextField) -> Bool { parent.onSubmit(); return false }
        func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            guard parent.editable else { return false }
            let next = ((textField.text ?? "") as NSString).replacingCharacters(in: range, with: string).lowercased()
            let allowed = parent.subject == .spelling ? "abcdefghijklmnopqrstuvwxyz" : "0123456789"
            return next.count <= (parent.subject == .spelling ? 12 : 2) && next.allSatisfy { allowed.contains($0) }
        }
    }
}
