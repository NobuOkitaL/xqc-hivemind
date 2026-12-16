import Foundation

private extension String {
    func match(_ pattern: String) -> String? {
        range(of: "(?i)" + pattern, options: .regularExpression).map { String(self[$0]) }
    }
}

struct Engine {
    private struct Scene: Decodable {
        let cue: String
        let reactions, callbacks: [String]
    }
    private let rules: [(NSRegularExpression, Scene)]
    init(url: URL) throws {
        let scenes = try JSONDecoder().decode([Scene].self, from: Data(contentsOf: url))
        guard scenes.count == 23, scenes.allSatisfy({ !$0.reactions.isEmpty && !$0.callbacks.isEmpty }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        rules = try scenes.map { (try NSRegularExpression(pattern: $0.cue, options: .caseInsensitive), $0) }
    }

    func rewrite(_ raw: String, previous: String = "", reactions: [String] = []) -> String? {
        guard raw.utf16.count <= 6000 else { return nil }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"[\x00-\x1f]+"#, with: " ", options: .regularExpression)
        guard !text.isEmpty else { return nil }
        // Keep the original contiguous. Only analyze the unquoted prose.
        let mask = text.replacingOccurrences(of: #"`[^`]*`|“[^”]*”|「[^」]*」|"[^"]*"|https?://[^\s，。！？；]+|(?:[a-zA-Z]:\\|/)[^\s，。！？；]+"#, with: "_", options: .regularExpression)
        let chinese = (mask.match("[一-鿿a-z]") == nil ? text : mask).match("[一-鿿]") != nil
        let sentence = text + (text.match("[。！？.!?…]$") == nil ? (chinese ? "。" : ".") : "")
        func pick(_ values: String...) -> String { values.randomElement()! }
        // Insert reactions only at generated boundaries, never inside the original.
        let slots = [0, 1, 2].shuffled()
        let beats = Dictionary(uniqueKeysWithValues: zip(slots, reactions))
        let opening = beats[0].map { $0 + " " } ?? ""
        let middle = beats[1].map { " " + $0 + " " } ?? ""
        func english() -> String {
            let intro = pick("Okay, look.", "Bro, lock in.", "Chat, picture this.", "Okay, hold up.", "Yo, listen up.")
            let line: String
            if mask.match("load|speed|slow|performance|latency") != nil {
                line = "I click, wait, start doubting the click, click again, and boom, both of them land. Bro, that little gap is brutal."
            } else if mask.match("animation|button|click|layout|interface") != nil {
                line = "Picture me clicking once. If I have to lean in like a referee watching a slow-motion replay to see what moved, dude, what are we doing?"
            } else if mask.match("bug|error|crash|disconnect") != nil {
                line = "I can picture it working perfectly the second somebody comes over to look at it. Then I sit back down and bang, there it is again."
            } else {
                line = "You could give me the world's prettiest explanation and I'd still be pointing at the same spot going, dude, right here."
            }
            return [opening + intro, sentence + middle, line, beats[2] ?? pick("You know what I mean?", "Right?", "That's the bit, dude.", "Lock in.")].joined(separator: " ")
        }
        var topics: [(Scene, String)] = []
        var limit: String?, change: String?, symptom: String?
        for part in mask.components(separatedBy: CharacterSet(charactersIn: "，,。；;！？!?")) where chinese {
            let clause = part.trimmingCharacters(in: .whitespaces)
            if clause.match("^(?:另外|还有|但|然后|也|请|先|注意|暂时|这次|千万|并且|一定|记得)*(?:不要|别|不许|请勿|不得|不准|不能|不允许|无需|不用|不改|不动|不做|禁止|仅限|保留|只读|只看|只给|只允许|只能|只分析|保持)") != nil {
                if limit == nil && clause.count <= 32 && clause.match("[_（）(){}]") == nil { limit = clause }
                continue
            }
            if clause.match("[_（）(){}]|如果|假如|不要|禁止|不许|避免|不能|别让") != nil { continue }
            if change == nil, let pair = clause.match("[把将].{1,18}?(?:改成|换成|改为|替换成|调整为|变成).{1,18}$"),
               let split = pair.range(of: "替换成|调整为|改成|换成|改为|变成", options: .regularExpression) {
                change = "左边是「\(pair[..<split.lowerBound].dropFirst())」，右边是「\(pair[split.upperBound...])」，我手指头现在指着右边啊，bro。你要是转一圈回来又给我左边那个，我真的会笑。"
            }
            if symptom == nil, let split = clause.range(of: "之后|以后|后|时", options: .regularExpression),
               clause[..<split.lowerBound].count >= 2, String(clause[split.upperBound...]).match("消失|卡住|没反应|闪退|崩溃|报错|丢失|白屏|断开") != nil {
                symptom = "我跟你演一遍啊，第一步，\(clause[..<split.lowerBound])。第二步？没有第二步了，\(clause[split.upperBound...])。Chat，我这操作有这么大威力吗？"
            }
            guard topics.count < 4 else { continue }
            for (regex, scene) in rules {
                guard let hit = regex.firstMatch(in: clause, range: NSRange(clause.startIndex..., in: clause)) else { continue }
                if !topics.contains(where: { $0.0.cue == scene.cue }) { topics.append((scene, (clause as NSString).substring(with: hit.range))) }
                break
            }
        }
        let quantity = mask.match(#"(?<![\d.,])\d+(?:\.\d+)?\s*(?:ms|fps|秒钟?|分钟|小时|帧|毫秒|天|次|个|%|MB|GB)"#)
        func render() -> String {
            if !chinese { return english() }
            var out = opening + pick("Okay，先看这儿，", "Chat，你们跟我想一下这个画面啊，", "Yo，lock in，", "Bro，等一下，听好了。", "Okay, look，来，咱们就说这件事，") + sentence + middle
            if let detail = change ?? symptom { out += detail }
            else if topics.isEmpty {
                out += pick("我跟你讲啊，光是这几个字往那儿一摆，大家都说懂了。真到各自说自己理解的是什么，等一下，怎么每个人说的都是另一件事？", "我都能想象那家伙把袖子一卷，准备顺手把隔壁几个活儿也包了。Bro，咱画的线就在这儿。")
            }
            for (scene, label) in topics { out += scene.reactions.randomElement()!.replacingOccurrences(of: "$", with: label) }
            if let n = quantity { out += pick("等下，\(n)，对，我刚才特地把这个数拎出来讲的，bro。", "你看，刚才那个「\(n)」，别给我听成一个模模糊糊的差不多啊。") }
            if let l = limit {
                out += "重点是「\(l)」。"
                if l.match("接口|API") != nil && l.match("保留|保持|不改|不要改|别改|不动|禁止修改") != nil {
                    out += pick("里头厨师怎么颠锅我不管，外面点菜的人可还拿着原来那份菜单啊。", "别回头所有调用它的家伙都站门口拿着旧钥匙进不去了，那就搞笑了。")
                } else { out += "Chat，帮我记住这句，别一进 cook 模式就把它忘了。" }
            } else if let (scene, label) = topics.first { out += scene.callbacks.randomElement()!.replacingOccurrences(of: "$", with: label) }
            else { out += "要是拿手指给我指一下，哪儿最能看出来这件事有没有说到点上？" }
            if let ending = beats[2] { return out + " " + ending }
            return out + pick(" Lock in.", " 就这意思。", " You know what I mean?", " Okay，就这块。", " Right?")
        }
        var result = render()
        for _ in 0..<12 where result == previous { result = render() }
        return result
    }
}
