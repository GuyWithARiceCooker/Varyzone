import SwiftUI

struct WritingPanel: View {
    @Bindable var entry: Entry
    let glowColor: Color

    @FocusState private var isEditorFocused: Bool

    var body: some View {
        VStack {
            Group {
#if os(macOS)
                MacBlinkingTextEditor(text: $entry.body, glowColor: glowColor)
#else
                TextEditor(text: $entry.body)
                    .focused($isEditorFocused)
                    .scrollContentBackground(.hidden)
#endif
            }
            .onChange(of: entry.body) {
                entry.updatedAt = .now
            }
        }
        .padding(16)
        .frame(width: 480, height: 320)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
#if os(iOS)
        .task {
            await Task.yield()
            isEditorFocused = true
        }
#endif
    }
}
