import SwiftUI
import UIKit
import GameController

/// Receives external-keyboard input while the game uses its own touch keyboard.
struct HardwareKeyboard: UIViewRepresentable {
    var active: Bool
    var onKey: (String) -> Void
    func makeUIView(context: Context) -> KeyReceiver {
        let view = KeyReceiver()
        view.onKey = onKey
        return view
    }
    func updateUIView(_ view: KeyReceiver, context: Context) {
        view.onKey = onKey
        view.acceptsKeys = active
        view.updateFocus()
    }
}

final class KeyReceiver: UIView, UIKeyInput {
    var onKey: (String) -> Void = { _ in }
    var acceptsKeys = false
    override var canBecomeFirstResponder: Bool { acceptsKeys }
    func updateFocus() {
        if acceptsKeys && window != nil && !isFirstResponder { becomeFirstResponder() }
        if !acceptsKeys && isFirstResponder { resignFirstResponder() }
    }
    override var inputView: UIView? { UIView(frame: .zero) }
    var hasText: Bool { true }
    var autocorrectionType: UITextAutocorrectionType = .no
    var autocapitalizationType: UITextAutocapitalizationType = .none
    func insertText(_ text: String) {
        for char in text {
            onKey(char == "\n" || char == "\r" ? "ENTER" : String(char))
        }
    }
    func deleteBackward() { onKey("⌫") }
    override var keyCommands: [UIKeyCommand]? {
        [UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(escape)),
         UIKeyCommand(input: "\t", modifierFlags: [], action: #selector(nextTarget))]
    }
    @objc private func escape() { onKey("ESC") }
    @objc private func nextTarget() { onKey("LOCK NEXT") }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        inputAssistantItem.leadingBarButtonGroups = []
        inputAssistantItem.trailingBarButtonGroups = []
        updateFocus()
    }
}

private struct ExternalKeyboardKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var externalKeyboardConnected: Bool {
        get { self[ExternalKeyboardKey.self] }
        set { self[ExternalKeyboardKey.self] = newValue }
    }
}

private struct HardwareKeyboardObserver: ViewModifier {
    @State private var connected = false
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.environment(\.externalKeyboardConnected, connected)
            .onAppear(perform: refresh)
            .onChange(of: scenePhase) { _, _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: .GCKeyboardDidConnect).receive(on: RunLoop.main)) { _ in refresh() }
            .onReceive(NotificationCenter.default.publisher(for: .GCKeyboardDidDisconnect).receive(on: RunLoop.main)) { _ in refresh() }
    }

    private func refresh() { connected = GCKeyboard.coalesced != nil }
}

extension View {
    func observeHardwareKeyboard() -> some View { modifier(HardwareKeyboardObserver()) }
}
