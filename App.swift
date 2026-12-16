import SwiftUI
import Carbon

struct Selection {
    let element: AXUIElement
    let range: AXValue
    let text: String
    let app: NSRunningApplication

    static func read(_ app: NSRunningApplication) -> Selection? {
        guard AXIsProcessTrusted(), app.processIdentifier != getpid() else { return nil }
        func get(_ node: AXUIElement, _ key: String) -> CFTypeRef? {
            var result: CFTypeRef?
            guard AXUIElementCopyAttributeValue(node, key as CFString, &result) == .success else { return nil }
            return result
        }
        let target = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(target, 0.6)
        guard let focus = get(target, kAXFocusedUIElementAttribute), CFGetTypeID(focus) == AXUIElementGetTypeID() else { return nil }
        let node = focus as! AXUIElement
        guard get(node, kAXSubroleAttribute) as? String != kAXSecureTextFieldSubrole,
              let text = get(node, kAXSelectedTextAttribute) as? String, !text.isEmpty,
              let range = get(node, kAXSelectedTextRangeAttribute), CFGetTypeID(range) == AXValueGetTypeID() else { return nil }
        return Selection(element: node, range: range as! AXValue, text: text, app: app)
    }
    var writable: Bool {
        var value = DarwinBoolean(false)
        return AXUIElementIsAttributeSettable(element, kAXSelectedTextAttribute as CFString, &value) == .success && value.boolValue
    }
    func replace(with output: String) -> Bool {
        var old = CFRange(), new = CFRange()
        guard !app.isTerminated, let now = Selection.read(app), CFEqual(now.element, element), now.text.utf8.elementsEqual(text.utf8),
              AXValueGetValue(range, .cfRange, &old), AXValueGetValue(now.range, .cfRange, &new), old.location == new.location, old.length == new.length, writable else { return false }
        return AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, output as CFString) == .success
    }
}

@MainActor final class Draft: ObservableObject {
    let engine: Engine
    weak var editor: PromptTextView?
    private var deck = MemeDeck()
    @Published var waiting = "Let him cook…"
    func load(_ value: String) {
        cancel(); selection = nil; result = ""
        if let editor {
            editor.window?.makeFirstResponder(editor)
            editor.replaceDraft(value)
        }
        source = value
    }
    @Published var source = "" {
        didSet { if !source.utf8.elementsEqual(oldValue.utf8) { cancel(); result = ""; selection = nil; note = "" } }
    }
    @Published var result = ""
    @Published var note = ""
    @Published var selection: Selection?
    @Published var shortcut = "⌃⇧X"
    init(engine: Engine) { self.engine = engine }
    var valid: Bool { source.utf16.count <= 6000 && !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    @Published var config = APIConfig.saved
    @Published var settings = false
    @Published var intensity: Intensity = .rage
    @Published var busy = false
    private var current: Task<Void, Never>?
    func cancel() {
        current?.cancel(); current = nil; busy = false; note = ""
    }
    func ai() {
        guard editor?.hasMarkedText() != true, valid, !busy, !settings else { return }
        guard let config else { settings = true; return }
        let input = source, style = intensity, chosen = Set(deck.draw(style))
        waiting = ["Chat, let him cook…", "Lock in. 开始整活…", "Clueless → 认真思考中…"].randomElement()!
        busy = true; note = "正在改写…"; result = ""
        current = Task {
            defer { if !Task.isCancelled { busy = false; current = nil } }
            do {
                try Task.checkCancellation()
                let token = try config.key()
                let output = try await RewriteAPI.rewrite(input, intensity: style, config: config, token: token, memes: chosen)
                guard !Task.isCancelled else { return }
                result = output
                note = "AI · \(style.rawValue) · 请核对要求后再使用"
            } catch {
                guard !Task.isCancelled else { return }
                note = (error as? APIProblem)?.localizedDescription ?? "连接失败或超时，请检查网络和 API 地址"
            }
        }
    }
    func generate() {
        guard editor?.hasMarkedText() != true else { return }
        cancel()
        let reactions = valid ? deck.draw(intensity).map(\.reaction) : []
        result = engine.rewrite(source, previous: result, reactions: reactions) ?? ""
        note = result.isEmpty ? "请输入 1–6000 个 UTF-16 单元的普通文本" : "本地扩写 · 未调用 API"
    }
    func paste() {
        guard let value = NSPasteboard.general.string(forType: .string), !value.isEmpty else { note = "剪贴板里没有文字"; return }
        load(value)
    }
    func copy() {
        guard !result.isEmpty else { return }
        let board = NSPasteboard.general
        board.clearContents()
        note = board.setString(result, forType: .string) ? "已复制，可用 ⌘V 粘贴" : "复制失败，请手动选择文本"
    }
    func replace() {
        guard let target = selection, !result.isEmpty else { return }
        selection = nil
        if target.replace(with: result) {
            note = "已替换选区，未发送"
            target.app.activate(options: [])
        } else { note = "选区已变或应用不支持写回，请复制结果" }
    }
}

#if !EDITOR_TEST
@main @MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var draft: Draft!
    private var window: NSWindow!
    private var status: NSStatusItem!
    private var hotkey: EventHotKeyRef?
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        do { draft = Draft(engine: try Engine(url: Bundle.main.resourceURL!.appendingPathComponent("Scenes.json"))) }
        catch { NSAlert(error: error).runModal(); NSApp.terminate(nil); return }
        setupMenus()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 790, height: 720), styleMask: [.titled,.closable,.miniaturizable,.resizable], backing: .buffered, defer: false)
        window.title = "xQc Hivemind"
        window.appearance = NSAppearance(named: .darkAqua)
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(srgbRed: 0.065, green: 0.058, blue: 0.094, alpha: 1)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Editor(draft: draft))
        window.setContentSize(NSSize(width: 790, height: 720))
        window.center()
        if CommandLine.arguments.contains("--smoke-test") {
            draft.source = "优化首页加载速度，不改接口"; draft.generate()
            precondition(draft.result.contains(draft.source) && window.contentView != nil)
            print("App loaded, window created, scenes available")
            NSApp.terminate(nil); return
        }
        window.setFrameAutosaveName("HivemindEditor")
        registerShortcut(); show()
        if draft.config == nil || CommandLine.arguments.contains("--configure") {
            DispatchQueue.main.async { self.draft.settings = true }
        }
    }
    func registerShortcut() {
        let id = EventHotKeyID(signature: 0x58514346, id: 1)
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        draft.shortcut = ""
        guard InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.capture() }
            return noErr
        }, 1, &spec, nil, nil) == noErr else { return }
        for (key, name) in [(kVK_ANSI_X,"⌃⇧X"),(kVK_F9,"⌃⇧F9")] {
            if RegisterEventHotKey(UInt32(key), UInt32(controlKey | shiftKey), id, GetApplicationEventTarget(), 0, &hotkey) == noErr {
                draft.shortcut = name; break
            }
        }
    }
    func capture() {
        if NSApp.isActive || draft.settings { show(); return }
        draft.cancel(); draft.selection = nil
        if let app = NSWorkspace.shared.frontmostApplication, let selected = Selection.read(app) {
            guard selected.text.utf16.count <= 6000 else { draft.note = "选区超过 6000，请缩短后重试"; show(); return }
            draft.load(selected.text)
            draft.selection = selected.writable ? selected : nil
            if draft.selection == nil { draft.note = "此应用仅支持读取，请复制结果" }
        } else {
            draft.selection = nil
            draft.note = AXIsProcessTrusted() ? "没读到选区，原稿未变。可复制后点「粘贴原稿」" : "读取选区需要辅助功能权限，也可手动粘贴"
        }
        show()
    }
    @objc func show() { NSApp.activate(ignoringOtherApps: true); window.makeKeyAndOrderFront(nil) }
    @objc func paste() { if !draft.settings { draft.paste() }; show() }
    @objc func configure() { show(); draft.settings = true }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { show(); return true }
    func setupMenus() {
        let bar = NSMenu()
        func menu(_ name: String) -> NSMenu {
            let m = NSMenu(title: name); let item = NSMenuItem(); item.submenu = m; bar.addItem(item); return m
        }
        func commands(_ m: NSMenu) {
            m.addItem(withTitle: "显示 xQc Hivemind", action: #selector(show), keyEquivalent: "0").target = self
            m.addItem(withTitle: "粘贴原稿", action: #selector(paste), keyEquivalent: "V").target = self
            m.addItem(.separator())
            m.addItem(withTitle: "退出 xQc Hivemind", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        }
        let app = menu("xQc Hivemind")
        app.addItem(withTitle: "关于 xQc Hivemind", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        app.addItem(withTitle: "隐藏 xQc Hivemind", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "API 设置…", action: #selector(configure), keyEquivalent: ",").target = self
        commands(app)
        let edit = menu("编辑")
        for (name, action, key) in [("撤销","undo:","z"),("重做","redo:","Z"),("剪切","cut:","x"),("复制","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")] {
            edit.addItem(withTitle: name, action: Selector(action), keyEquivalent: key)
        }
        let windows = menu("窗口"); NSApp.windowsMenu = windows
        windows.addItem(withTitle: "关闭", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windows.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        NSApp.mainMenu = bar
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: "xQc Hivemind")
        let dropdown = NSMenu(); commands(dropdown); status.menu = dropdown
    }
}

#endif
