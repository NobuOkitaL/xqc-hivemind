import SwiftUI

private let ink = Color(red: 0.065, green: 0.058, blue: 0.094)
private let panel = Color(red: 0.112, green: 0.105, blue: 0.152)
private let lilac = Color(red: 0.76, green: 0.64, blue: 1)
private let acid = Color(red: 0.73, green: 1, blue: 0.38)
private let amber = Color(red: 1, green: 0.81, blue: 0.29)
private let muted = Color(red: 0.70, green: 0.68, blue: 0.77)
private let mono = Font.system(size: 11, weight: .bold, design: .monospaced)

private struct HiveFace: View {
    let mode: Intensity
    var body: some View {
        Canvas { context, size in
            let u = floor(size.width / 16)
            func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Color) {
                let rect = CGRect(x: CGFloat(x)*u, y: CGFloat(y)*u, width: CGFloat(w)*u, height: CGFloat(h)*u)
                context.fill(Path(rect), with: .color(c))
            }
            for x in [0,11] { box(x,3,5,4,lilac); box(x+1,2,3,1,.white); box(x+1,4,3,4,lilac) }
            for x in [5,10] { box(x,1,1,4,amber); box(x-1,0,2,1,amber) }
            box(4,4,8,10,amber); box(2,6,12,6,amber); box(3,5,10,8,amber)
            box(4,11,8,2,ink); box(7,14,2,1,amber)
            switch mode {
            case .cook: box(4,8,3,1,ink); box(9,8,3,1,ink)
            case .rage:
                box(3,6,2,1,ink); box(5,7,2,2,ink); box(9,7,2,2,ink); box(11,6,2,1,ink)
            case .hive: box(3,6,10,4,ink); box(5,7,2,2,acid); box(9,7,2,2,acid)
            }
        }.frame(width: 48, height: 48).accessibilityHidden(true)
    }
}

private struct KeyStyle: ButtonStyle {
    var color: Color = .white
    var selected = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold))
            .foregroundStyle(selected ? ink : color).lineLimit(1)
            .padding(.horizontal, 13).frame(height: 34)
            .background(selected ? color : color.opacity(0.075), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color.opacity(selected ? 0 : 0.15)))
            .contentShape(Rectangle()).opacity(!enabled ? 0.46 : configuration.isPressed ? 0.7 : 1)
    }
}

struct Editor: View {
    @ObservedObject var draft: Draft
    @State private var focus = false
    @AppStorage("hive.editor.ratio") private var ratio = 0.48
    @GestureState private var delta: CGFloat = 0
    @State private var hover = false
    private var accent: Color {
        switch draft.intensity { case .cook: return acid; case .rage: return amber; case .hive: return lilac }
    }
    private var header: some View {
        HStack(spacing: 12) {
            HiveFace(mode: draft.intensity)
            VStack(alignment: .leading, spacing: 2) {
                Text("xQc Hivemind").font(.system(size: 23, weight: .black, design: .rounded))
                Text(draft.busy ? "MEGA COOKING..." : !draft.result.isEmpty ? "ABSOLUTE CINEMA" : "CHAT, WHAT ARE WE COOKING?")
                    .font(mono).tracking(1).foregroundStyle(accent)
            }.fixedSize()
            Spacer()
            Button { draft.settings = true } label: {
                HStack(spacing: 7) {
                    Circle().fill(draft.config == nil ? amber : acid).frame(width: 6, height: 6)
                    Text(draft.config?.model ?? "配置 API").truncationMode(.middle).frame(maxWidth: 175, alignment: .trailing).fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "gearshape")
                }
            }.buttonStyle(KeyStyle(color: lilac)).help("API 设置  ⌘,").accessibilityLabel("API 设置")
        }
    }
    private var input: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                Text("01  /  INPUT").font(mono).foregroundStyle(lilac)
                Text("原稿").font(.headline)
                Spacer()
                Text("\(draft.source.utf16.count) / 6000").font(mono).foregroundStyle(draft.source.utf16.count > 6000 ? Color.red : muted)
                Button("清空") { draft.load("") }.disabled(draft.source.isEmpty)
                Button { draft.paste() } label: { Label("粘贴", systemImage: "doc.on.clipboard") }.help("替换整份原稿  ⇧⌘V")
            }.buttonStyle(.borderless).padding(.horizontal, 16).frame(height: 37)
            Divider().padding(.horizontal, 14)
            DraftEditor(draft: draft, focused: $focus).padding(.vertical, 3)
        }.background(panel, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(focus ? lilac.opacity(0.8) : .white.opacity(0.13)).allowsHitTesting(false))
    }
    private var controls: some View {
        HStack(spacing: 6) {
            ForEach(Intensity.allCases, id: \.self) { mode in
                Button { draft.intensity = mode } label: {
                    HStack(spacing: 5) {
                        Image(systemName: mode == .cook ? "cup.and.saucer.fill" : mode == .rage ? "flame.fill" : "hexagon.fill")
                        Text(mode == .cook ? "Chill" : mode.rawValue)
                    }
                }.buttonStyle(KeyStyle(color: mode == draft.intensity ? accent : muted, selected: mode == draft.intensity))
                    .disabled(draft.busy).help(mode.direction).accessibilityAddTraits(draft.intensity == mode ? .isSelected : [])
            }
            Spacer()
            Button("本地扩写") { draft.generate() }.disabled(!draft.valid || draft.busy).buttonStyle(KeyStyle(color: muted)).help("本地随机融梗，不发送原稿")
            if draft.busy {
                Button("取消改写") { draft.cancel() }.buttonStyle(KeyStyle(color: amber)).keyboardShortcut(.cancelAction)
            } else {
                Button { draft.ai() } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                        Text(draft.result.isEmpty ? "AI 改写" : "AI 换一版").bold()
                        Text("⌘↩").font(mono)
                    }
                }.buttonStyle(KeyStyle(color: acid, selected: true)).keyboardShortcut(.return, modifiers: .command).disabled(!draft.valid)
            }
        }
    }
    private var output: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                Text("02  /  OUTPUT").font(mono).foregroundStyle(acid)
                Text("改写结果").font(.headline)
                Spacer()
                if draft.selection != nil { Button("替换原选区") { draft.replace() }.disabled(draft.result.isEmpty) }
                Button { draft.copy() } label: { Label("复制结果", systemImage: "doc.on.doc") }
                    .keyboardShortcut("c", modifiers: [.command, .shift]).disabled(draft.result.isEmpty)
            }.buttonStyle(.borderless).padding(.horizontal, 16).frame(height: 37)
            Divider().padding(.horizontal, 14)
            if draft.result.isEmpty {
                HStack(spacing: 10) {
                    if draft.busy { ProgressView().controlSize(.small) }
                    else { Text("( •̀ᴗ•́ )و").foregroundStyle(lilac).font(.title3) }
                    Text(draft.busy ? draft.waiting : "等你开麦，chat。按 ⌘↩ 改写。").foregroundStyle(muted)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    Text(verbatim: draft.result).font(.system(size: 15)).textSelection(.enabled).lineSpacing(5)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                }.id(draft.result)
            }
        }.background(panel, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.1)).allowsHitTesting(false))
    }
    private var footer: some View {
        HStack {
            Text(draft.note.isEmpty ? draft.config.map { "AI 改写发送至 \($0.endpoint.host ?? "") · 本地扩写不联网" } ?? "未配置 API · 本地扩写可用" : draft.note)
                .lineLimit(2).help(draft.note)
            Spacer()
            Button(draft.shortcut.isEmpty ? "辅助功能" : "读取选区  \(draft.shortcut)") {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }.buttonStyle(.borderless).help("打开系统辅助功能设置，允许读取和替换选区")
        }.font(.callout).foregroundStyle(muted).frame(height: 30)
    }
    var body: some View {
        VStack(spacing: 12) {
            header
            GeometryReader { proxy in
                let available = max(220, proxy.size.height - 66)
                let top = min(available - 105, max(115, available * ratio + delta))
                VStack(spacing: 0) {
                    input.frame(height: top)
                    Capsule().fill(hover ? lilac : muted.opacity(0.5)).frame(width: 46, height: 4)
                        .frame(maxWidth: .infinity).frame(height: 20).contentShape(Rectangle())
                        .onHover { hover = $0 }
                        .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                            .updating($delta) { value, state, _ in state = value.translation.height }
                            .onEnded { value in ratio = min(available - 105, max(115, available * ratio + value.translation.height)) / available })
                        .onTapGesture(count: 2) { ratio = 0.48 }.help("拖动调整高度，双击重置")
                        .accessibilityLabel("调整原稿高度").accessibilityAdjustableAction { direction in ratio = min(0.85, max(0.15, ratio + (direction == .increment ? 0.05 : -0.05))) }
                    controls.frame(height: 34).padding(.bottom, 12)
                    output.frame(height: available - top)
                }
            }
            footer
        }.padding(.horizontal, 22).padding(.vertical, 14).frame(minWidth: 620, minHeight: 530)
            .background(ink).tint(lilac).preferredColorScheme(.dark)
            .sheet(isPresented: $draft.settings, onDismiss: { if let editor = draft.editor { editor.window?.makeFirstResponder(editor) } }) { APISettings(draft: draft) }
    }
}
