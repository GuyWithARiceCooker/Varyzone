#if os(macOS)
import AppKit
import SwiftUI

struct MacBlinkingTextEditor: NSViewRepresentable {
    @Binding var text: String
    let glowColor: Color

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let textView = TwoBlinkTextView()
        textView.string = text
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.isEditable = true
        textView.isSelectable = true
        textView.drawsBackground = false
        textView.textColor = .labelColor
        textView.insertionPointColor = .labelColor
        textView.font = .systemFont(ofSize: NSFont.systemFontSize)
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.minSize = .zero
        textView.maxSize = NSSize(
            width: CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.glowColor = NSColor(glowColor)
        textView.allowsUndo = true
        context.coordinator.editor = textView

        let scrollView = NSScrollView()
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? TwoBlinkTextView else { return }
        textView.glowColor = NSColor(glowColor)

        if textView.string != text && !textView.hasMarkedText() {
            let selectedRanges = textView.selectedRanges
            context.coordinator.previousText = text
            textView.string = text
            textView.selectedRanges = selectedRanges
        }

        // Force the window to be key and the text view to be first responder
        textView.claimFocus()
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String
        var previousText: String
        fileprivate weak var editor: TwoBlinkTextView?

        init(text: Binding<String>) {
            _text = text
            previousText = text.wrappedValue
        }

        func textDidChange(_ notification: Notification) {
            guard let editor = notification.object as? TwoBlinkTextView else { return }
            editor.recordTypedGlyphs(from: previousText, to: editor.string)
            previousText = editor.string
            text = editor.string
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            editor?.restartCaretBlink()
        }
    }
}

@MainActor
fileprivate final class TwoBlinkTextView: NSTextView {
    private struct GlyphGlow {
        var range: NSRange
        let createdAt: Date
    }

    private let glowDuration: TimeInterval = 2.0
    private var offTransitions = 0
    private var glyphGlows: [GlyphGlow] = []
    private var fadeTask: Task<Void, Never>?
    var glowColor: NSColor = .systemTeal
    private var hasClaimedFocus = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        claimFocus()
    }

    func claimFocus() {
        guard let window else { return }
        // Activate the app and make this window key so keystrokes arrive here
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        if window.firstResponder !== self {
            window.makeFirstResponder(self)
        }
        if !hasClaimedFocus {
            hasClaimedFocus = true
            restartCaretBlink()
        }
        // Retry once after a short delay in case SwiftUI layout hasn't finished
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self, let window = self.window else { return }
            if window.firstResponder !== self {
                NSApp.activate()
                window.makeKeyAndOrderFront(nil)
                window.makeFirstResponder(self)
            }
        }
    }

    override func becomeFirstResponder() -> Bool {
        let didBecomeFirstResponder = super.becomeFirstResponder()
        if didBecomeFirstResponder {
            restartCaretBlink()
        }
        return didBecomeFirstResponder
    }

    override func drawInsertionPoint(in rect: NSRect, color: NSColor, turnedOn flag: Bool) {
        guard window?.firstResponder === self else {
            super.drawInsertionPoint(in: rect, color: color, turnedOn: flag)
            return
        }

        let shouldDrawCaret: Bool
        if flag {
            shouldDrawCaret = true
        } else if offTransitions < 2 {
            offTransitions += 1
            shouldDrawCaret = false
        } else {
            // After two blinks, stay on and glow
            shouldDrawCaret = true
        }

        if shouldDrawCaret {
            drawGlowOutline(around: rect, alpha: 0.95)
        }
        super.drawInsertionPoint(in: rect, color: color, turnedOn: shouldDrawCaret)
    }

    override func draw(_ dirtyRect: NSRect) {
        drawRecentGlyphGlows(in: dirtyRect)
        super.draw(dirtyRect)
    }

    func restartCaretBlink() {
        offTransitions = 0
        needsDisplay = true
    }

    func recordTypedGlyphs(from oldText: String, to newText: String) {
        guard oldText != newText else { return }
        let oldCharacters = Array(oldText)
        let newCharacters = Array(newText)
        var prefixCount = 0
        while prefixCount < oldCharacters.count,
              prefixCount < newCharacters.count,
              oldCharacters[prefixCount] == newCharacters[prefixCount] {
            prefixCount += 1
        }

        var suffixCount = 0
        while suffixCount < oldCharacters.count - prefixCount,
              suffixCount < newCharacters.count - prefixCount,
              oldCharacters[oldCharacters.count - suffixCount - 1]
                == newCharacters[newCharacters.count - suffixCount - 1] {
            suffixCount += 1
        }

        let prefixLength = oldCharacters[..<prefixCount]
            .reduce(0) { $0 + String($1).utf16.count }
        let oldChangedLength = oldCharacters[prefixCount..<(oldCharacters.count - suffixCount)]
            .reduce(0) { $0 + String($1).utf16.count }
        let newChangedLength = newCharacters[prefixCount..<(newCharacters.count - suffixCount)]
            .reduce(0) { $0 + String($1).utf16.count }
        let oldRange = NSRange(location: prefixLength, length: oldChangedLength)
        let newRange = NSRange(location: prefixLength, length: newChangedLength)
        let shift = newRange.length - oldRange.length

        glyphGlows = glyphGlows.compactMap { glow in
            if NSMaxRange(glow.range) <= oldRange.location {
                return glow
            }
            if glow.range.location >= NSMaxRange(oldRange) {
                var shiftedGlow = glow
                shiftedGlow.range.location += shift
                return shiftedGlow
            }
            return nil
        }

        if newRange.length > 0 {
            (newText as NSString).enumerateSubstrings(
                in: newRange,
                options: .byComposedCharacterSequences
            ) { [weak self] _, range, _, _ in
                self?.glyphGlows.append(GlyphGlow(range: range, createdAt: .now))
            }
        }

        restartCaretBlink()
        if !glyphGlows.isEmpty {
            startGlowFade()
        }
    }

    private func startGlowFade() {
        guard fadeTask == nil else { return }
        fadeTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(30))
                guard !Task.isCancelled else { break }
                let now = Date.now
                glyphGlows.removeAll { now.timeIntervalSince($0.createdAt) >= glowDuration }
                needsDisplay = true
                if glyphGlows.isEmpty {
                    break
                }
            }
            fadeTask = nil
        }
    }

    private func drawRecentGlyphGlows(in dirtyRect: NSRect) {
        guard let layoutManager, let textContainer else { return }
        let now = Date.now

        for glow in glyphGlows {
            let age = now.timeIntervalSince(glow.createdAt)
            guard age < glowDuration else { continue }
            let alpha = CGFloat(1 - age / glowDuration)
            let glyphRange = layoutManager.glyphRange(
                forCharacterRange: glow.range,
                actualCharacterRange: nil
            )
            layoutManager.enumerateEnclosingRects(
                forGlyphRange: glyphRange,
                withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
                in: textContainer
            ) { [weak self] rect, _ in
                guard let self else { return }
                let viewRect = rect.offsetBy(
                    dx: self.textContainerOrigin.x,
                    dy: self.textContainerOrigin.y
                )
                guard viewRect.intersects(dirtyRect) else { return }
                self.drawGlowOutline(around: viewRect, alpha: alpha)
            }
        }
    }

    private func drawGlowOutline(around rect: NSRect, alpha: CGFloat) {
        let outline = NSBezierPath(
            roundedRect: rect.insetBy(dx: -1.5, dy: -1),
            xRadius: 2,
            yRadius: 2
        )
        outline.lineWidth = 0.75

        let shadow = NSShadow()
        shadow.shadowColor = glowColor.withAlphaComponent(alpha)
        shadow.shadowBlurRadius = 8 * alpha
        shadow.shadowOffset = .zero

        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        glowColor.withAlphaComponent(alpha).setStroke()
        outline.stroke()
        NSGraphicsContext.restoreGraphicsState()
    }
}
#endif
