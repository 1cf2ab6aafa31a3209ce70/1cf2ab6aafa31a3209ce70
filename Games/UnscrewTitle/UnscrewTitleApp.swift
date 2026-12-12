import GamePlatform
import SwiftUI

@main
struct UnscrewTitleApp: App {
    @StateObject private var host = UnscrewTitleApp.makeHost()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("--shell-large-text") {
                ModuleShellView(host: host, forceReducedMotion: arguments.contains("--shell-reduced-motion"))
                    .dynamicTypeSize(.accessibility5)
            } else {
                ModuleShellView(host: host, forceReducedMotion: arguments.contains("--shell-reduced-motion"))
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
