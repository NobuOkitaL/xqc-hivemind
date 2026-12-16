import SwiftUI

@main @MainActor struct EditorTests {
    static func main() throws {
        _ = NSApplication.shared
        let draft = Draft(engine: try Engine(url: URL(fileURLWithPath: "Scenes.json")))
        draft.config = nil
        let host = NSHostingView(rootView: Editor(draft: draft))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 530), styleMask: [.titled,.resizable], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        func settle() {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.10))
            host.layoutSubtreeIfNeeded()
        }
        settle()
        guard let text = draft.editor else { fatalError("Missing editor") }
        window.makeFirstResponder(text); settle()
        precondition(text.placeholderVisible && !text.isAutomaticQuoteSubstitutionEnabled && !text.isAutomaticDashSubstitutionEnabled && !text.isAutomaticSpellingCorrectionEnabled)
        let input = "第一行\n第二行"
        text.insertText(input, replacementRange: NSRange(location: NSNotFound, length: 0)); settle()
        precondition(draft.source == input)
        let external = String(repeating: "新稿", count: 100)
        draft.load(external); settle()
        precondition(draft.source == external && text.string == external)
        text.undoManager?.undo(); settle()
        precondition(draft.source == input && text.string == input)
        text.undoManager?.redo(); settle()
        precondition(draft.source == external && text.string == external)
        draft.load(""); settle()
        text.setMarkedText("nihao", selectedRange: NSRange(location: 5, length: 0), replacementRange: NSRange(location: NSNotFound, length: 0)); settle()
        precondition(text.hasMarkedText() && !text.placeholderVisible)
        text.insertText("你好", replacementRange: text.markedRange()); settle()
        precondition(!text.hasMarkedText() && draft.source == "你好" && text.string == draft.source)
        let before = text.enclosingScrollView!.bounds.height
        window.setContentSize(NSSize(width: 900, height: 960)); settle()
        precondition(text.enclosingScrollView!.bounds.height > before)
        draft.load(String(repeating: "🐝", count: 3001)); settle()
        precondition(!draft.valid && text.string == draft.source)
        print("Editor: composition, undo/redo, text fidelity, resizing and input limits passed")
    }
}
