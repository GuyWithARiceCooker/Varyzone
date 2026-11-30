import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Entry.updatedAt, order: .reverse) private var entries: [Entry]
    @AppStorage("windowTransparency") private var transparency = TerminalBackgroundDefaults.transparency
    @AppStorage("windowBlurLevel") private var blurLevel = TerminalBackgroundDefaults.blurLevel
    @AppStorage("windowTintRed") private var tintRed = TerminalBackgroundDefaults.tintRed
    @AppStorage("windowTintGreen") private var tintGreen = TerminalBackgroundDefaults.tintGreen
    @AppStorage("windowTintBlue") private var tintBlue = TerminalBackgroundDefaults.tintBlue
    @AppStorage("themeIconX") private var themeIconX = 0.94
    @AppStorage("themeIconY") private var themeIconY = 0.08
    @State private var showingAppearanceSettings = false
    @State private var showingWritingPanel = false
    @State private var activeEntry: Entry?
    @GestureState private var iconDragOffset = CGSize.zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Rectangle()
                    .fill(backgroundMaterial)
                    .opacity(1 - transparency)
                    .overlay(tintColor.opacity(TerminalBackgroundDefaults.tintOpacity))
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: openWritingPanel)
                    .allowsHitTesting(!showingWritingPanel)

                if showingWritingPanel {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            showingWritingPanel = false
                        }
                }

                themeButton(in: geometry.size)

                if showingWritingPanel, let activeEntry {
                    WritingPanel(entry: activeEntry, glowColor: tintColor)
                        .transition(.opacity.combined(with: .scale))
                        .zIndex(1)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
#if os(macOS)
        .background {
            WindowTransparencyConfigurator()
                .allowsHitTesting(false)
        }
#endif
    }

    private func themeButton(in size: CGSize) -> some View {
        Button {
            showingWritingPanel = false
            showingAppearanceSettings.toggle()
        } label: {
            Image(systemName: "paintpalette")
                .font(.title3)
                .frame(width: 40, height: 40)
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .background {
            Circle()
                .fill(.regularMaterial)
                .overlay(Circle().fill(tintColor.opacity(0.24)))
        }
        .accessibilityLabel("Téma beállításai")
        .help("Téma beállításai — húzd az ikont az áthelyezéshez")
        .position(
            x: clampedIconX(in: size) + iconDragOffset.width,
            y: clampedIconY(in: size) + iconDragOffset.height
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 8)
                .updating($iconDragOffset) { value, state, _ in
                    state = value.translation
                }
                .onEnded { value in
                    let x = min(
                        max(clampedIconX(in: size) + value.translation.width, 24),
                        size.width - 24
                    )
                    let y = min(
                        max(clampedIconY(in: size) + value.translation.height, 24),
                        size.height - 24
                    )
                    themeIconX = Double(x / size.width)
                    themeIconY = Double(y / size.height)
                }
        )
        .popover(isPresented: $showingAppearanceSettings, arrowEdge: .top) {
            AppearanceSettingsView(
                transparency: $transparency,
                blurLevel: $blurLevel,
                tintRed: $tintRed,
                tintGreen: $tintGreen,
                tintBlue: $tintBlue,
                onReset: resetAppearance
            )
            .padding(20)
            .frame(width: 320)
        }
    }

    private func openWritingPanel() {
        if activeEntry == nil {
            if let latestEntry = entries.first {
                activeEntry = latestEntry
            } else {
                let entry = Entry(title: "Jegyzet")
                modelContext.insert(entry)
                activeEntry = entry
            }
        }
        showingWritingPanel = true
    }

    private func resetAppearance() {
        transparency = TerminalBackgroundDefaults.transparency
        blurLevel = TerminalBackgroundDefaults.blurLevel
        tintRed = TerminalBackgroundDefaults.tintRed
        tintGreen = TerminalBackgroundDefaults.tintGreen
        tintBlue = TerminalBackgroundDefaults.tintBlue
    }

    private func clampedIconX(in size: CGSize) -> CGFloat {
        min(max(CGFloat(themeIconX) * size.width, 24), size.width - 24)
    }

    private func clampedIconY(in size: CGSize) -> CGFloat {
        min(max(CGFloat(themeIconY) * size.height, 24), size.height - 24)
    }

    private var backgroundMaterial: Material {
        switch Int(blurLevel) {
        case 0: .ultraThin
        case 1: .thin
        case 2: .regular
        case 3: .thick
        default: .ultraThick
        }
    }

    private var tintColor: Color {
        Color(
            .sRGB,
            red: tintRed,
            green: tintGreen,
            blue: tintBlue,
            opacity: 1
        )
    }
}
