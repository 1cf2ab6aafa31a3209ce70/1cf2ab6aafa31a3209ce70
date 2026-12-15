#if os(iOS)
import GameCore
import SwiftUI
import UniformTypeIdentifiers

#if DEBUG
private struct ShellDiagnosticActionKey: EnvironmentKey {
    static let defaultValue: ((String) -> Void)? = nil
}
extension EnvironmentValues {
    public var shellDiagnosticAction: ((String) -> Void)? {
        get { self[ShellDiagnosticActionKey.self] }
        set { self[ShellDiagnosticActionKey.self] = newValue }
    }
}
#endif

/// Actions a title can place on its home screen. The shell still owns
/// loading, data recovery and presenting Settings.
public struct ShellHomeActions {
    public let canStart: Bool
    public let start: @MainActor () -> Void
    public let showSettings: @MainActor () -> Void
}

/// Common mobile UI and lifecycle integration. A title supplies its renderer
/// and active play controls as ordinary SwiftUI content, without a module protocol.
@MainActor
public struct SharedShellView<GameplayHost: View, GameplayControls: View>: View {
    @ObservedObject private var controller: ShellController
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var widthClass
    @State private var showingSettings = false
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @State private var completedArtworkRequest: LoadRequest?
    @State private var artworkDeadline: (request: LoadRequest, instant: ContinuousClock.Instant)?
    private let presentation: ShellPresentation
    private let forceReducedMotion: Bool
    private let resultSummary: () -> String?
    private let completedSetPresentation: () -> CompletedSetPresentation?
    private let successArtworkDuration: Duration?
    private let home: ((ShellHomeActions) -> AnyView)?
    private let gameplayHost: () -> GameplayHost
    private let gameplayControls: (Bool) -> GameplayControls

    public init(controller: ShellController, presentation: ShellPresentation,
                forceReducedMotion: Bool = false,
                resultSummary: @escaping () -> String? = { nil },
                completedSetPresentation: @escaping () -> CompletedSetPresentation? = { nil },
                successArtworkDuration: Duration? = nil,
                home: ((ShellHomeActions) -> AnyView)? = nil,
                @ViewBuilder gameplayHost: @escaping () -> GameplayHost,
                @ViewBuilder gameplayControls: @escaping (Bool) -> GameplayControls) {
        self.controller = controller
        self.presentation = presentation
        self.forceReducedMotion = forceReducedMotion
        self.resultSummary = resultSummary
        self.completedSetPresentation = completedSetPresentation
        self.successArtworkDuration = successArtworkDuration
        self.home = home
        self.gameplayHost = gameplayHost
        self.gameplayControls = gameplayControls
    }

    private var reducesMotion: Bool { reduceMotion || forceReducedMotion }
    private var canStart: Bool { controller.persistenceReady && !controller.recoveryRequired }

    @ViewBuilder
    private var settingsSheet: some View {
        let settings = SharedShellSettingsView(controller: controller, presentation: presentation)
#if DEBUG
        // UIKit supplies the system size to the sheet. Pass through only the
        // title's explicit fixture size so the real sheet can respond to changes.
        if ProcessInfo.processInfo.arguments.contains("--shell-large-text") {
            settings.dynamicTypeSize(dynamicTypeSize)
        } else {
            settings
        }
#else
        settings
#endif
    }

    private var saveStatus: String {
        if controller.isSaving { return "Saving local data…" }
        if controller.saveNeedsRetry { return "Save not confirmed" }
        return controller.persistenceMessage == nil && controller.persistenceReady
            ? "Local data saved" : "Local data needs attention"
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if page == "menu", let home {
                    home(ShellHomeActions(canStart: canStart, start: controller.start,
                                          showSettings: { showingSettings = true }))
                } else {
                    let title = Text(controller.flow.title.displayName).font(.largeTitle.bold())
                    if menuTitleIsHeading {
                        title.accessibilityAddTraits(.isHeader).accessibilityIdentifier("shell.menu")
                    } else {
                        title
                    }
                }
                // Keep Resume ahead of the frozen board and save details.
                // The board stays mounted and the secondary actions stay last.
                if case .paused(_, let reasons) = controller.flow.state {
                    ShellHeading("Paused", id: "shell.paused")
                    Text(reasons.contains(.audioInterruption) ? presentation.audioPauseMessage : presentation.pauseMessage)
                    if let message = controller.resumeMessage {
                        Text(message).foregroundStyle(.secondary)
                    }
                    ShellActionButton("Resume", id: "shell.resume", prominent: true, action: controller.resume)
                        .disabled(reasons.contains(.applicationInactive))
                }
                if showsGameplayHost {
                    gameplayHost()
                        .disabled(holdsVictoryArtwork)
                        .allowsHitTesting(!holdsVictoryArtwork)
                        .accessibilityHidden(true, isEnabled: holdsVictoryArtwork)
                }
                if controller.hasPersistence {
                    Text(saveStatus)
                        .accessibilityIdentifier("save.status")
                    if let message = controller.persistenceMessage {
                        Text(message).accessibilityIdentifier("save.message")
                        if controller.recoveryRequired {
                            ShellActionButton("Use recovered save", id: "save.recover", action: controller.acknowledgeRecovery)
                        } else {
                            ShellActionButton(controller.saveNeedsRetry ? "Retry save" : "Retry local data",
                                              id: "save.retry", action: controller.retryPersistence)
                                .disabled(controller.isSaving)
                        }
                    }
                    if displayedSetCompletion == nil && !controller.progress.completedLevels.isEmpty {
                        Text("Completed levels: \(controller.progress.completedLevels.count)").accessibilityIdentifier("save.progress")
                    }
                }
                if !holdsVictoryArtwork && (page != "menu" || home == nil) {
                    content
                }
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition($scrollPosition)
        .accessibilityIdentifier("shell.scroll")
        .background(Color(.systemGroupedBackground))
        .overlay(alignment: .top) {
            // The page scrolls behind the status bar; without a backdrop its
            // text runs into the clock, which the audit reports as text with
            // no accessibility element (S-8). A zero-height strip at the top
            // of the safe area extends its background up over the bar.
            Color.clear
                .frame(height: 0)
                .background(Color(.systemGroupedBackground).ignoresSafeArea(edges: .top))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .sheet(isPresented: $showingSettings) {
            settingsSheet
                // Leave room for a save warning below Feedback even when
                // the player increases text size with Settings open.
                .presentationSizing(.page)
        }
        .onAppear {
            controller.finishSplash()
            controller.setReducedMotion(reducesMotion)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            controller.setApplicationActive(phase == .active)
        }
        .onChange(of: reducesMotion) { _, enabled in
            controller.setReducedMotion(enabled)
            if enabled, let request = winningArtworkRequest {
                completedArtworkRequest = request
            }
        }
        .task(id: winningArtworkRequest) {
            await waitForVictoryArtwork()
        }
        .onChange(of: visiblePage) { _, _ in
            // Keep the final board position and defer focus until the result is shown.
            guard !holdsVictoryArtwork else { return }
            // Start compact menus and results with their first actions in view.
            // Moves, save updates and changes in pause reasons keep their offset.
            if showsGameplayHost || (page == "menu" && home != nil) || winningArtworkRequest != nil
                || (usesCompactAccessibilityLayout && (page == "menu" || page == "result")) {
                scrollPosition.scrollTo(edge: .top)
            }
            // A page change removes the control that has keyboard focus. Left
            // alone, Full Keyboard Access keeps its highlight on the removed
            // control whenever nothing takes its place, so ask the focus system
            // to choose again once the new page is laid out. VoiceOver is told
            // the screen changed.
            UIAccessibility.post(notification: .screenChanged, argument: nil)
            DispatchQueue.main.async {
                guard let window = UIApplication.shared.connectedScenes
                    .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first,
                      let focus = UIFocusSystem.focusSystem(for: window) else { return }
                focus.requestFocusUpdate(to: window)
                focus.updateFocusIfNeeded()
            }
        }
    }

    private var usesCompactAccessibilityLayout: Bool {
        widthClass == .compact && dynamicTypeSize.isAccessibilitySize
    }

    private var menuTitleIsHeading: Bool {
        usesCompactAccessibilityLayout && page == "menu"
            && controller.flow.title.displayName == presentation.menuHeading
    }

    private var menuInstructions: some View {
        Text(presentation.menuMessage).accessibilityIdentifier("shell.menu.instructions")
    }

    private var displayedSetCompletion: CompletedSetPresentation? {
        guard case .result(_, .success) = controller.flow.state else { return nil }
        return completedSetPresentation()
    }

    @ViewBuilder
    private var content: some View {
        switch controller.flow.state {
        case .splash:
            ProgressView(presentation.openingMessage)
                .accessibilityIdentifier("shell.splash")
        case .menu:
            VStack(alignment: .leading, spacing: 20) {
                if !menuTitleIsHeading {
                    ShellHeading(presentation.menuHeading, id: "shell.menu")
                }
                if !usesCompactAccessibilityLayout { menuInstructions }
                ShellActionButton(presentation.startLabel, id: "shell.start", prominent: true, action: controller.start)
                    .disabled(!canStart)
                ShellActionButton("Settings", id: "shell.settings") { showingSettings = true }
                if usesCompactAccessibilityLayout { menuInstructions }
            }
        case .loading:
            ProgressView(presentation.loadingMessage)
                .accessibilityIdentifier("shell.loading")
            ShellActionButton("Back to menu", id: "shell.menu.back", action: controller.returnToMenu)
        case .playing:
            gameplayControls(reducesMotion)
        case .paused:
            ShellActionButton(presentation.restartLabel, id: "shell.restart", action: controller.restart)
            ShellActionButton("Settings", id: "shell.settings") { showingSettings = true }
            ShellActionButton("Back to menu", id: "shell.menu.back", action: controller.returnToMenu)
        case .result(_, let outcome):
            let completion = displayedSetCompletion
            let summary = resultSummary()
            let heading = outcome == .success ? presentation.successHeading : presentation.failureHeading
            let retryLabel = outcome == .success ? presentation.successRetryLabel : presentation.retryLabel
            let message = outcome == .success ? presentation.successMessage : presentation.failureMessage
            let actionBeforeMessage = usesCompactAccessibilityLayout && completion == nil && summary == nil
            ShellHeading(completion?.heading ?? heading,
                         id: outcome == .success ? "shell.result.success" : "shell.result.failure")
            if completion == nil && !actionBeforeMessage {
                Text(message)
            }
            if let summary {
                Text(summary).accessibilityIdentifier("shell.result.summary")
            }
            ShellActionButton(completion?.replayLabel ?? retryLabel,
                              id: "shell.result.retry", prominent: true, action: controller.restart)
            if actionBeforeMessage {
                Text(message)
            }
            ShellActionButton("Back to menu", id: "shell.result.menu", action: controller.returnToMenu)
        case .loadFailed(_, let message):
            ShellHeading("Unable to start", id: "shell.load-error")
            Text(message)
            ShellActionButton("Try again", id: "shell.load.retry", prominent: true, action: controller.restart)
            ShellActionButton("Back to menu", id: "shell.menu.back", action: controller.returnToMenu)
        }
    }

    /// The page the flow state shows; requests, pause reasons and outcomes do not change it.
    private var page: String {
        switch controller.flow.state {
        case .splash: return "splash"
        case .menu: return "menu"
        case .loading: return "loading"
        case .playing: return "playing"
        case .paused: return "paused"
        case .result: return "result"
        case .loadFailed: return "loadFailed"
        }
    }

    private var showsGameplayHost: Bool {
        switch controller.flow.state {
        case .playing, .paused: return true
        default: return holdsVictoryArtwork
        }
    }

    private var winningArtworkRequest: LoadRequest? {
        guard let successArtworkDuration, successArtworkDuration > .zero,
              case .result(let request, .success) = controller.flow.state else { return nil }
        return request
    }

    private var holdsVictoryArtwork: Bool {
        guard let request = winningArtworkRequest else { return false }
        return !reducesMotion && completedArtworkRequest != request
    }

    private var visiblePage: String {
        holdsVictoryArtwork ? "victory artwork" : page
    }

    private func waitForVictoryArtwork() async {
        guard let request = winningArtworkRequest, let duration = successArtworkDuration,
              completedArtworkRequest != request else { return }
        if !reducesMotion {
            // Reuse the deadline if SwiftUI cancels and recreates the task.
            let clock = ContinuousClock()
            let deadline: ContinuousClock.Instant
            if let artworkDeadline, artworkDeadline.request == request {
                deadline = artworkDeadline.instant
            } else {
                deadline = clock.now.advanced(by: duration)
                artworkDeadline = (request, deadline)
            }
            do {
                try await clock.sleep(until: deadline, tolerance: nil)
            } catch {
                return
            }
        }
        guard !Task.isCancelled, winningArtworkRequest == request else { return }
        completedArtworkRequest = request
    }
}

/// Common, accessible action styling for both shell pages and title controls.
public struct ShellActionButton: View {
    private let title: String
    private let identifier: String
    private let prominent: Bool
    private let action: () -> Void
    #if DEBUG
    @Environment(\.shellDiagnosticAction) private var diagnosticAction
    #endif

    public init(_ title: String, id: String, prominent: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.identifier = id
        self.prominent = prominent
        self.action = action
    }

    public var body: some View {
        Button {
            #if DEBUG
            diagnosticAction?(identifier)
            #endif
            action()
        } label: {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .tint(prominent ? .teal : .accentColor)
        .accessibilityIdentifier(identifier)
    }
}

/// Put Pause ahead of long lists of moves so it stays within easy reach.
public struct BoardPauseButton: View {
    private let pause: @MainActor () -> Void

    public init(action: @escaping @MainActor () -> Void) {
        pause = action
    }

    public var body: some View {
        Button(action: pause) {
            Label("Pause", systemImage: "pause.fill")
                .font(.headline)
                // Hierarchical .primary inherits the low-contrast button tint.
                .foregroundStyle(Color.primary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .tint(.teal)
        .accessibilityIdentifier("shell.pause")
        .accessibilityHint("Resume from the same position.")
    }
}

/// Keep the decision local to the play page. Cancelling leaves the current
/// session and its undo history untouched.
public struct EndBoardButton: View {
    private let end: @MainActor () -> Void
    @State private var confirming = false

    public init(action: @escaping @MainActor () -> Void) {
        end = action
    }

    public var body: some View {
        Button { confirming = true } label: {
            Label {
                Text("End board").foregroundStyle(.primary)
            } icon: {
                Image(systemName: "xmark.circle").foregroundStyle(.red)
            }
            .font(.body)
            .frame(minHeight: 44)
            .padding(.horizontal, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("shell.fail")
        .accessibilityHint("Asks before discarding this attempt.")
        .frame(maxWidth: .infinity)
        .alert("End this board?", isPresented: $confirming) {
            Button("Keep playing", role: .cancel) {}
            Button("End board", role: .destructive, action: end)
        } message: {
            Text("You can’t resume this attempt.")
        }
    }
}

public struct ShellHeading: View {
    private let title: String
    private let identifier: String

    public init(_ title: String, id: String) {
        self.title = title
        self.identifier = id
    }

    public var body: some View {
        Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader).accessibilityIdentifier(identifier)
    }
}

@MainActor
private struct SharedShellSettingsView: View {
    @ObservedObject var controller: ShellController
    let presentation: ShellPresentation
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.defaultMinListRowHeight) private var rowHeight
    @State private var confirmation: LocalDataAction?
    @State private var exportDocument: SaveExportDocument?
    @State private var showingExporter = false

    var body: some View {
        ScrollViewReader { scroll in
            settingsPage
                .onChange(of: revealRetry, initial: true) { _, reveal in
                    // Keep Feedback first. On narrow screens the warning
                    // appears below the fold at accessibility text sizes.
                    if reveal { scroll.scrollTo(SettingsSaveWarning.retryID) }
                }
        }
    }

    private var revealRetry: Bool {
        widthClass == .compact && textSize.isAccessibilitySize
            && controller.saveNeedsRetry && !controller.isSaving
    }

    private var settingsPage: some View {
        let compactSections = widthClass == .regular && !textSize.isAccessibilitySize
        return NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        SettingsHeader(title: "Feedback")
                        Toggle("Sound effects", isOn: Binding(get: { controller.flow.settings.soundEnabled },
                            set: { controller.updateSettings(sound: $0) }))
                            .accessibilityIdentifier("settings.sound")
                    }
                    Toggle("Music", isOn: Binding(get: { controller.flow.settings.musicEnabled },
                        set: { controller.updateSettings(music: $0) }))
                        .accessibilityIdentifier("settings.music")
                    Toggle("Haptics", isOn: Binding(get: { controller.flow.settings.hapticsEnabled },
                        set: { controller.updateSettings(haptics: $0) }))
                        .accessibilityIdentifier("settings.haptics")
                }
                .disabled(!controller.persistenceReady || controller.recoveryRequired)
                SettingsSaveWarning(controller: controller)
                Section {
                    LabeledContent("Language") {
                        Text(presentation.languageName).foregroundStyle(Color.primary)
                    }
                    Text(presentation.languageMessage)
                } header: {
                    SettingsHeader(title: "Language")
                }
                if let fallback = presentation.materialOptions.first {
                    let options = presentation.materialOptions
                    let selected = options.first { $0.id == controller.flow.settings.materialID } ?? fallback
                    Section {
                        NavigationLink {
                            MaterialSettingsView(controller: controller, options: options, fallback: fallback)
                        } label: {
                            MaterialSummaryLabel(selection: selected.displayLabel)
                        }
                        .accessibilityLabel("Materials")
                        .accessibilityValue(selected.label)
                        .accessibilityIdentifier("settings.materials")
                    }
                    .disabled(!controller.persistenceReady || controller.recoveryRequired)
                }
                Section {
                    if controller.hasPersistence {
                        Text("Settings and progress stay on this device.")
                            .accessibilityIdentifier("settings.storage")
                        Text("Automatic backup and sync are disabled.")
                            .accessibilityIdentifier("settings.backup")
                        Text("Uninstalling the app or losing this device can erase local data.")
                            .accessibilityIdentifier("settings.storage-loss")
                    } else {
                        Text("Settings apply to this session and reset when the app closes.")
                    }
                }
                if controller.hasPersistence {
                    Section {
                        if controller.saveNeedsRetry {
                            Text("Retry the save before exporting your changes.")
                        } else if let message = controller.persistenceMessage {
                            Text(message).accessibilityIdentifier("settings.save-message")
                        }
                        Text("Export saves a JSON copy in Files.")
                            .accessibilityIdentifier("settings.export-copy")
                        Text("Your chosen Files provider may transfer the copy. The developer receives nothing.")
                            .accessibilityIdentifier("settings.export-transfer")
                        Text("You keep control of exported copies after resetting or deleting local data.")
                            .accessibilityIdentifier("settings.export-retention")
                        Button {
                            Task {
                                do {
                                    exportDocument = SaveExportDocument(data: try await controller.exportLocalData())
                                    showingExporter = true
                                } catch { controller.reportExportFailure(error) }
                            }
                        } label: {
                            LocalDataLabel(title: "Export local data", symbol: "square.and.arrow.up")
                        }.accessibilityIdentifier("save.export")
                            .disabled(!controller.canExportLocalData)
                        Button(role: .destructive) { confirmation = .reset } label: {
                            LocalDataLabel(title: "Reset progress", symbol: "arrow.counterclockwise")
                        }.accessibilityIdentifier("save.reset")
                        Button(role: .destructive) { confirmation = .delete } label: {
                            LocalDataLabel(title: "Delete local data", symbol: "trash")
                        }.accessibilityIdentifier("save.delete")
                    } header: {
                        SettingsHeader(title: "Local data")
                    }
                }
            }
            .accessibilityIdentifier("settings.form")
            .modifier(SettingsScrollEdge())
            // Leave room for the feedback switches below the title when
            // the last row scrolls into view on a full-width iPad.
            .listSectionSpacing(compactSections ? .compact : .default)
            .contentMargins(.bottom, compactSections ? 8 : nil, for: .scrollContent)
            .environment(\.defaultMinListRowHeight, compactSections ? 48 : rowHeight)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(.systemGroupedBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .alert(confirmation == .delete ? "Delete local data?" : "Reset progress?", isPresented: Binding(get: { confirmation != nil }, set: { if !$0 { confirmation = nil } })) {
                Button("Cancel", role: .cancel) { confirmation = nil }
                Button(confirmation == .delete ? "Delete local data" : "Reset progress", role: .destructive) {
                    if confirmation == .delete { controller.deleteLocalData() } else { controller.resetProgress() }
                    confirmation = nil
                }
            } message: {
                Text(confirmation == .delete ? "Remove this title’s progress, preferences and recovery files from this device. Other titles and exported copies are unchanged." : "Remove this title’s progress and close the current session. Keep all preferences. This cannot be undone.")
            }
            .fileExporter(isPresented: $showingExporter, document: exportDocument, contentType: .json, defaultFilename: "\(controller.flow.title.id)-save") { result in
                if case .failure(let error) = result { controller.reportExportFailure(error) }
                exportDocument = nil
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("settings.done")
                        .tint(doneTint)
                }
            }
        }
    }

    /// iOS 18 draws Done in the accent tint on the sheet's bar, which falls
    /// below 4.5:1; iOS 26 draws it in the primary color.
    private var doneTint: Color? {
        if #available(iOS 26, *) { return nil }
        return Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(red: 0.39, green: 0.69, blue: 1, alpha: 1)
                : UIColor(red: 0, green: 0.35, blue: 0.8, alpha: 1)
        })
    }
}

private struct SettingsScrollEdge: ViewModifier {
    @Environment(\.horizontalSizeClass) private var widthClass

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.scrollEdgeEffectHidden(true, for: .top)
                .contentMargins(.top, widthClass == .compact ? 12 : nil, for: .scrollContent)
        } else {
            content
        }
    }
}

@MainActor
private struct SettingsSaveWarning: View {
    static let retryID = "settings.save-retry"
    @ObservedObject var controller: ShellController
    var retryScrollID = SettingsSaveWarning.retryID

    var body: some View {
        if controller.saveNeedsRetry, let message = controller.persistenceMessage {
            Section {
                Text("Save not confirmed. \(message)")
                    .accessibilityIdentifier("settings.save-message")
                ShellActionButton("Retry save", id: Self.retryID, action: controller.retryPersistence)
                    .disabled(controller.isSaving)
                    .id(retryScrollID)
            }
        }
    }
}

@MainActor
private struct MaterialSettingsView: View {
    private static let retryScrollID = "materials.save-retry"
    @ObservedObject var controller: ShellController
    let options: [ShellMaterialOption]
    let fallback: ShellMaterialOption

    var body: some View {
        ScrollViewReader { scroll in
            materialsForm
                .onChange(of: controller.saveNeedsRetry, initial: true) { _, reveal in
                    if reveal { scroll.scrollTo(Self.retryScrollID) }
                }
        }
        .navigationTitle("Materials")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var materialsForm: some View {
        let selected = options.first { $0.id == controller.flow.settings.materialID } ?? fallback
        return Form {
            if !controller.saveNeedsRetry, let message = controller.persistenceMessage {
                Section {
                    Text(message).accessibilityIdentifier("settings.save-message")
                }
            }
            SettingsSaveWarning(controller: controller, retryScrollID: Self.retryScrollID)
            Section {
                ForEach(options) { option in
                    Button {
                        if option.id != selected.id { controller.updateSettings(materialID: option.id) }
                    } label: {
                        HStack {
                            Text(option.displayLabel)
                                .font(.body)
                                .foregroundStyle(Color.primary)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            if option.id == selected.id {
                                Image(systemName: "checkmark")
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .accessibilityLabel(option.label)
                    .accessibilityIdentifier("settings.material.\(option.label)")
                    .accessibilityAddTraits(option.id == selected.id ? .isSelected : [])
                }
            }
            .disabled(!controller.persistenceReady || controller.recoveryRequired)
        }
        .accessibilityIdentifier("settings.materials-form")
    }
}

private struct MaterialSummaryLabel: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let selection: String

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            Text("Materials")
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            if !textSize.isAccessibilitySize {
                Spacer(minLength: 0)
            }
            Text(selection)
                .font(.body)
                .foregroundStyle(Color.primary)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(textSize.isAccessibilitySize ? .leading : .trailing)
        }
    }
}

/// Style section headings consistently inside Form headers and rows.
private struct SettingsHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.primary)
            .textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A local-data action with primary-colored text: the accent and destructive
/// colors fall below 4.5:1 as text, so they color only the symbol.
private struct LocalDataLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        Label {
            Text(title).foregroundStyle(Color.primary)
        } icon: {
            Image(systemName: symbol)
        }
    }
}

private enum LocalDataAction { case reset, delete }

private struct SaveExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
#endif
