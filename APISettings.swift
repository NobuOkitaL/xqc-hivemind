import SwiftUI

struct APISettings: View {
    @ObservedObject var draft: Draft
    @State private var address = APIConfig.saved?.endpoint.absoluteString ?? "https://api.deepseek.com/chat/completions"
    @State private var model = APIConfig.saved?.model ?? "deepseek-flash"
    @FocusState private var enteringKey: Bool
    @State private var secret = ""
    @State private var error = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("独立 API", systemImage: "network").font(.title2.bold())
            Text("使用 OpenAI 兼容的 Chat Completions 接口。保存不会发送请求。")
            Form {
                TextField("API 地址", text: $address)
                TextField("模型 ID", text: $model)
                SecureField("API Key", text: $secret).focused($enteringKey)
            }.textFieldStyle(.roundedBorder)
            if let config = try? APIConfig(address: address, model: model) {
                Text("请求地址：\(config.endpoint.absoluteString)").textSelection(.enabled).font(.callout)
            }
            Text("可填服务商的 Base URL 或完整接口地址。仅域名时自动补 /v1/chat/completions。\n密钥保存在系统钥匙串。留空沿用同一接口已保存的密钥。")
                .foregroundStyle(.secondary).font(.callout).fixedSize(horizontal: false, vertical: true)
            if !error.isEmpty { Text(error).foregroundStyle(.red) }
            HStack {
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    do {
                        let config = try APIConfig(address: address, model: model)
                        try config.save(secret: secret)
                        draft.cancel(); draft.config = config; draft.note = "API 已保存，点击 AI 改写开始"
                        dismiss()
                    } catch { self.error = error.localizedDescription }
                }.keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width: 510).onAppear { enteringKey = true }
    }
}
