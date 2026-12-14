#if os(iOS)
import SwiftUI

extension EnvironmentValues {
    // Keep a stable reference in the environment, exposing only the action
    // to the title. A freshly bound closure can invalidate every reader.
    @Entry fileprivate var playingController: ShellController?

    /// The same Pause action as ModulePlayContext, for controls embedded
    /// in the board. A paused board stays mounted without an action.
    public var pauseGameplay: (@MainActor () -> Void)? {
        guard let playingController else { return nil }
        return { playingController.pause() }
    }
}

/// The shared shell around a registered module. A title can supply a custom
/// home screen while the shell continues to handle its actions and local data.
@MainActor
public struct ModuleShellView<Module: GameModule>: View {
    @ObservedObject private var host: ModuleHost<Module>
    private let forceReducedMotion: Bool
    private let successArtworkDuration: Duration?
    private let home: ((ShellHomeActions) -> AnyView)?

    public init(host: ModuleHost<Module>, forceReducedMotion: Bool = false,
                successArtworkDuration: Duration? = nil) {
        self.host = host
        self.forceReducedMotion = forceReducedMotion
        self.successArtworkDuration = successArtworkDuration
        self.home = nil
    }

    public init<Home: View>(host: ModuleHost<Module>, forceReducedMotion: Bool = false,
                           successArtworkDuration: Duration? = nil,
                           @ViewBuilder home: @escaping (ShellHomeActions) -> Home) {
        self.host = host
        self.forceReducedMotion = forceReducedMotion
        self.successArtworkDuration = successArtworkDuration
        self.home = { AnyView(home($0)) }
    }

    public var body: some View {
        SharedShellView(controller: host.controller, presentation: host.module.presentation,
                        forceReducedMotion: forceReducedMotion,
                        resultSummary: { host.module.session.resultSummary },
                        completedSetPresentation: { host.module.session.completedSetPresentation },
                        successArtworkDuration: successArtworkDuration,
                        home: home) {
            host.module.makeGameplay()
                .environment(\.playingController, showsPlayControls ? host.controller : nil)
        } gameplayControls: { reducesMotion in
            host.module.makeControls(ModulePlayContext(reducesMotion: reducesMotion,
                                                       pause: host.controller.pause))
        }
    }

    private var showsPlayControls: Bool {
        if host.controller.flow.inputIsActive { return true }
        if let successArtworkDuration, successArtworkDuration > .zero,
           case .result(_, .success) = host.controller.flow.state { return true }
        return false
    }
}
#endif
