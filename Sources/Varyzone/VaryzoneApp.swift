import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#endif

@main
struct VaryzoneApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let configuration = ModelConfiguration(
                schema: Schema([Entry.self]),
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic
            )
            modelContainer = try ModelContainer(
                for: Entry.self,
                configurations: configuration
            )
        } catch {
            fatalError("Nem sikerült létrehozni az adatbázist: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 720, height: 480)
#if os(macOS)
        .windowStyle(.hiddenTitleBar)
#endif
        .modelContainer(modelContainer)
    }
}

#if os(macOS)
struct WindowTransparencyConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowTransparencyView {
        WindowTransparencyView()
    }

    func updateNSView(_ nsView: WindowTransparencyView, context: Context) {
        nsView.makeWindowTransparent()
    }
}

final class WindowTransparencyView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        makeWindowTransparent()
    }

    func makeWindowTransparent() {
        guard let window else { return }
        window.isOpaque = false
        window.backgroundColor = .clear
        window.isMovableByWindowBackground = true
        window.styleMask.insert(.fullSizeContentView)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        // Ensure the window can become key (required for keyboard input)
        window.styleMask.insert(.titled)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }
}
#endif
