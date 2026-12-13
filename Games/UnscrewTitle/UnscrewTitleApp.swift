import GamePlatform
import SwiftUI

@main
struct UnscrewTitleApp: App {
    @StateObject private var host = UnscrewTitleApp.makeHost()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            let shell = ModuleShellView(host: host, forceReducedMotion: arguments.contains("--shell-reduced-motion"))
                .modifier(SeededAccessibilityViolation(arguments: arguments))
            if arguments.contains("--shell-large-text") {
                shell.dynamicTypeSize(.accessibility5)
            } else {
                shell
            }
            #else
            ModuleShellView(host: host)
            #endif
        }
    }

    /// The whole composition root: shared storage, shared feedback, this module.
    @MainActor
    private static func makeHost() -> ModuleHost<UnscrewTitleModule> {
        let module = UnscrewTitleModule()
        let storage = TitleStorage.open(titleID: module.title.id)
        return ModuleHost(module: module, feedback: ShellFeedbackController(),
                          store: storage.store, storageError: storage.errorMessage)
    }
}

#if DEBUG
/// The audit must detect this unlabeled, undersized button in a disposable UI test fixture.
private struct SeededAccessibilityViolation: ViewModifier {
    let arguments: [String]

    func body(content: Content) -> some View {
        if arguments.contains("--ui-test-fixture"), arguments.contains("--ui-test-seed-accessibility-violation") {
            content.overlay {
                Button {} label: { Rectangle().fill(Color(white: 0.9)).frame(width: 20, height: 20) }
                    .accessibilityIdentifier("seeded.violation")
            }
        } else {
            content
        }
    }
}
#endif
