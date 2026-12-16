import SwiftUI

// Draw from the live text storage: an IME's marked text isn't in the binding yet.
final class PromptTextView: NSTextView {
    let history = UndoManager()
    override var undoManager: UndoManager? { history }
    var placeholderVisible: Bool { string.isEmpty && !hasMarkedText() }
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if placeholderVisible {
            let origin = textContainerOrigin
            let rect = NSRect(x: origin.x + (textContainer?.lineFragmentPadding ?? 0), y: origin.y,
                              width: max(0, bounds.width - 2 * origin.x - 10), height: 58)
            ("试试：保存按钮往右挪，取消按钮别动。" as NSString).draw(in: rect, withAttributes: [
                .font: font ?? NSFont.systemFont(ofSize: 15), .foregroundColor: NSColor.secondaryLabelColor])
        }
    }
    override func didChangeText() {
        super.didChangeText()
        needsDisplay = true
    }
    func replaceDraft(_ value: String) {
        if hasMarkedText() { unmarkText() }
        guard !string.utf8.elementsEqual(value.utf8) else { return }
        breakUndoCoalescing()
        insertText(value, replacementRange: NSRange(location: 0, length: string.utf16.count))
        breakUndoCoalescing()
        scrollRangeToVisible(selectedRange())
    }
}

struct DraftEditor: NSViewRepresentable {
    @ObservedObject var draft: Draft
    @Binding var focused: Bool
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: DraftEditor
        var syncing = false
        init(_ parent: DraftEditor) { self.parent = parent }
        func textDidBeginEditing(_ notification: Notification) { parent.focused = true }
        func textDidEndEditing(_ notification: Notification) { parent.focused = false; textDidChange(notification) }
        func textDidChange(_ notification: Notification) {
            guard !syncing, let text = notification.object as? NSTextView, !text.hasMarkedText() else { return }
            if !parent.draft.source.utf8.elementsEqual(text.string.utf8) { parent.draft.source = text.string }
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        let text = PromptTextView(frame: NSRect(origin: .zero, size: scroll.contentSize))
        text.isRichText = false
        text.importsGraphics = false
        text.allowsUndo = true
        text.usesFindBar = true
        text.drawsBackground = false
        text.isVerticallyResizable = true
        text.isHorizontallyResizable = false
        text.autoresizingMask = [.width]
        text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        text.textContainer?.containerSize = NSSize(width: scroll.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        text.textContainer?.widthTracksTextView = true
        text.textContainerInset = NSSize(width: 11, height: 9)
        text.font = .systemFont(ofSize: 15)
        text.textColor = .labelColor
        text.insertionPointColor = .systemPurple
        text.isAutomaticQuoteSubstitutionEnabled = false
        text.isAutomaticDashSubstitutionEnabled = false
        text.isAutomaticTextReplacementEnabled = false
        text.isAutomaticSpellingCorrectionEnabled = false
        text.isContinuousSpellCheckingEnabled = false
        text.setAccessibilityLabel("原稿")
        text.string = draft.source
        text.delegate = context.coordinator
        scroll.documentView = text
        draft.editor = text
        DispatchQueue.main.async { if !draft.settings { text.window?.makeFirstResponder(text) } }
        return scroll
    }
    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let text = scroll.documentView as? PromptTextView, !text.hasMarkedText(),
              !text.string.utf8.elementsEqual(draft.source.utf8) else { return }
        context.coordinator.syncing = true
        defer { context.coordinator.syncing = false }
        text.replaceDraft(draft.source)
    }
}
