import SwiftUI

@main struct LetterInvadersApp: App {
    @State private var showingAcademy = false

    var body: some Scene {
        WindowGroup {
            GameView(externalInputEnabled: !showingAcademy, openAcademy: { showingAcademy = true })
                .fullScreenCover(isPresented: $showingAcademy) {
                    JuniorView(closeAcademy: { showingAcademy = false })
                }
                .observeHardwareKeyboard()
                .preferredColorScheme(.dark)
        }
    }
}
