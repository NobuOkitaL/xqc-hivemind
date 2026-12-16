import Foundation
@main struct Tests {
    static func main() throws {
        let engine = try Engine(url: URL(fileURLWithPath: "Scenes.json"))
        let samples = ["帮我优化一下首页的加载速度，顺便调整按钮的动画，不要改动现有接口。", "语音输入的提示词读起来有点生硬，请改写得更自然。", "保留原文（包括标点，不能丢），调用 fn(a, b)，不要提交。", #"检查 C:\src\App.cs，保留“优化一下，别改掉这句话”，不要提交 Git。"#, "如果测试失败，就停止部署。只读检查，禁止写入。", "检查 `fn(a, b, c)` 和 https://swift.org/a,b?x=12.6，最多处理 3,000 条。", "Please fix the animation, keep the interface intact. Do not commit.", "优化性能", "改写提示词", "排查 WebSocket 在 60 秒后断开，只分析，不改代码。", "把柚子汽水换成冰镇乌龙茶", "打开仓库后装备栏消失了，先别改代码。"]
        for (index, raw) in samples.enumerated() {
            var seen = Set<String>(), last = ""
            for _ in 0..<100 {
                let output = engine.rewrite(raw, previous: last)!
                precondition(output.contains(raw) && output != last && output.utf16.count > raw.utf16.count + 70, "case \(index): \(output)")
                for c in "（）()" { precondition(output.filter{$0 == c}.count == raw.filter{$0 == c}.count) }
                if index == 0 { precondition(output.contains("厨师") || output.contains("钥匙")) }
                if index == 1 { precondition(!output.contains("耳朵") && !output.contains("音效")) }
                if index == 9 { precondition(output.components(separatedBy: "60 秒").count >= 3) }
                if index == 10 { precondition(output.contains("「冰镇乌龙茶」")) }
                last = output; seen.insert(output)
            }
            precondition(seen.count >= 10)
            if index == 0 { print(last) }
        }
        for sample in [samples[0], samples[6]] {
            let beats = ["KEKW.", "Pog!", "Absolute Cinema."]
            let rewritten = engine.rewrite(sample, reactions: beats)!
            precondition(rewritten.contains(sample) && beats.allSatisfy { rewritten.contains($0) })
        }
        let large = String(repeating: "🍏", count: 3000)
        precondition(engine.rewrite(large)!.contains(large))
        precondition(engine.rewrite(large + "a") == nil && engine.rewrite(" \n\t") == nil)
        precondition(engine.rewrite("第一行\n第二行")!.contains("第一行 第二行"))
        print("1200 rewrites and input boundaries passed")
    }
}
