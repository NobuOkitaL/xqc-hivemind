import Foundation

private final class Requests: @unchecked Sendable {
    private let lock = NSLock()
    private var prompts: [String] = []
    func record(_ prompt: String) -> Int { lock.withLock { prompts.append(prompt); return prompts.count } }
    func reset() { lock.withLock { prompts = [] } }
    var snapshot: [String] { lock.withLock { prompts } }
}
private let requests = Requests()
private let english = "Make the homepage load faster. Keep the API unchanged."
private let chinese = "只读测试\n不要提交"

final class Stub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        precondition(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-only")
        precondition(request.httpMethod == "POST")
        let url = request.url!
        precondition(url.path.hasSuffix("/chat/completions"))
        var body = request.httpBody ?? Data()
        if let stream = request.httpBodyStream {
            stream.open(); defer { stream.close() }
            var block = [UInt8](repeating: 0, count: 2048)
            while true {
                let count = stream.read(&block, maxLength: 2048)
                if count <= 0 { break }
                body.append(contentsOf: block.prefix(count))
            }
        }
        let payload = try! JSONSerialization.jsonObject(with: body) as! [String:Any]
        let messages = payload["messages"] as! [[String:String]]
        let mode = url.pathComponents[1]
        let isEnglish = mode.hasPrefix("en")
        precondition(messages.count == 2 && messages[0]["role"] == "system" && messages[1]["role"] == "user")
        precondition(messages[1]["content"] == (isEnglish ? english : chinese) && payload["model"] as? String == "test")
        let attempt = requests.record(messages[0]["content"]!)
        precondition(attempt <= 2, "unbounded retry")
        if mode == "cancel" { return }
        let status = Int(mode) ?? 200
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
        client!.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        let mismatched = mode == "enBad" || (mode.hasSuffix("Retry") && attempt == 1)
        let text = mode == "empty" ? " " : (isEnglish != mismatched ? "Chat, make this load faster. Keep the API unchanged!" : "只读测试，不要提交！")
        let reason = mode == "cut" ? "length" : "stop"
        let result = mode == "broken" ? "bad" : #"{"choices":[{"message":{"content":"\#(text)"},"finish_reason":"\#(reason)"}]}"#
        client!.urlProtocol(self, didLoad: Data(result.utf8)); client!.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main enum APITests {
    static func call(_ mode: String, style: Intensity = .rage) async throws -> String {
        requests.reset()
        let transport = URLSessionConfiguration.ephemeral
        transport.protocolClasses = [Stub.self]
        let config = try APIConfig(address: "http://127.0.0.1/\(mode)", model: "test")
        return try await RewriteAPI.rewrite(mode.hasPrefix("en") ? english : chinese, intensity: style, config: config, token: "test-only", memes: Set(Meme.allCases), transport: transport)
    }
    static func main() async throws {
        for address in ["http://localhost", "http://localhost/v1/", "http://localhost/v1/chat/completions/"] {
            let item = try APIConfig(address: address, model: "test")
            precondition(item.endpoint.path == "/v1/chat/completions")
        }
        for address in ["", "file:///private", "http://remote.invalid", "https://a:b@localhost", "https://localhost/?secret=test"] {
            precondition((try? APIConfig(address: address, model: "test")) == nil)
        }
        var deck = MemeDeck()
        var last = Set<Meme>()
        for _ in 0..<100 {
            for (mode, count) in [(Intensity.cook, 1), (.rage, 2), (.hive, 3), (.hive, 3)] {
                let picks = Set(deck.draw(mode))
                precondition(picks.count == count && picks.isDisjoint(with: last))
                last = picks
            }
        }
        print("400 automatic meme draws passed")
        let chosen = Meme.instruction([.swarm, .fired])
        precondition(chosen.contains("Swarm") && chosen.contains("Fired") && !chosen.contains("I Lied"))
        let label = "Please move the ‘保存’ button to the right, keeping `取消` unchanged."
        for text in [english, label, "Fix it", "Check this error: 报错", "Fix this:\n```swift\nlet value = \"这是一段很长的中文测试文本\"\n```", "Move “保存并返回上一步” to the right."] {
            precondition(DraftLanguage.detect(text) == .english, text)
        }
        for text in [chinese, "优化 API 响应速度，保留 JSON 格式", "检查 `UserProfileView.swift` 的登录问题", "修复 React Native WebView 页面卡顿"] {
            precondition(DraftLanguage.detect(text) == .chinese, text)
        }
        precondition(DraftLanguage.english.accepts("Okay, move ‘保存’ right. Keep `取消` exactly as is!", original: label))
        precondition(!DraftLanguage.english.accepts("Okay, chat，帮我优化这个页面。", original: english))
        precondition(DraftLanguage.chinese.accepts("Okay, chat，只读检查，别提交！Mega Cook!", original: chinese))
        precondition(!DraftLanguage.chinese.accepts("Chat, keep the label `只读` and do not commit.", original: chinese))
        print("Mixed-language routing, quoted labels and code checks passed")
        for style in Intensity.allCases {
            let corrected = try await call("enRetry", style: style)
            let prompts = requests.snapshot
            guard prompts.count == 2, corrected.contains("load faster"), prompts[0] != prompts[1],
                  prompts.allSatisfy({ $0.range(of: #"\p{Han}"#, options: .regularExpression) == nil && $0.contains("English") && $0.contains("Swarm") }) else {
                print("FAIL: English draft, attempts:", prompts.count, "response:", corrected); exit(1)
            }
        }
        _ = try await call("enOK")
        precondition(requests.snapshot.count == 1)
        _ = try await call("zhRetry")
        precondition(requests.snapshot.count == 2 && requests.snapshot[0].contains("中文"))
        do { _ = try await call("enBad"); fatalError("accepted wrong language twice") }
        catch is APIProblem { precondition(requests.snapshot.count == 2) }
        print("English prompts, bilingual correction and retry limit passed")
        let out = try await call("ok")
        precondition(out == "只读测试，不要提交！")
        for mode in ["401", "403", "404", "429", "500", "302", "broken", "cut", "empty"] {
            do { _ = try await call(mode); fatalError(mode) } catch is APIProblem { precondition(requests.snapshot.count == 1) }
        }
        let pending = Task { try await call("cancel") }
        try await Task.sleep(for: .milliseconds(20)); pending.cancel()
        do { _ = try await pending.value; fatalError("cancellation") }
        catch { precondition(error is CancellationError || (error as? URLError)?.code == .cancelled) }
        print("API request, response, cancellation and endpoint tests passed")
    }
}
