enum Meme: String, CaseIterable {
    case swarm = "Swarm", cook = "Mega Cook", fired = "Fired", promoted = "Promoted", slop = "No Slop", lied = "I Lied"
    case kek = "KEKW", pog = "Pog", clueless = "Clueless", cinema = "Absolute Cinema"
    var cue: String {
        switch self {
        case .swarm: return "蜂群开会，把真正相关的几个对象叫到麦前，别真的启动代理"
        case .cook: return "把具体任务说成厨房出菜，拿捏火候"
        case .fired: return "把最离谱的错误拟人化，当场开除它"
        case .promoted: return "谁抓到了关键细节谁升主管"
        case .slop: return "点名一种看起来交付了但实际没解决问题的水货"
        case .lied: return "假装考考团队，马上揭开玩笑，不反转原始要求"
        case .kek: return "用直播间的笑声接住一个与任务有关的荒唐反差"
        case .pog: return "对最关键的一处预期效果发出短促惊叹"
        case .clueless: return "装作没发现真正的问题，下一秒反应过来"
        case .cinema: return "把最理想的一幕当成电影收尾"
        }
    }
    var englishCue: String {
        switch self {
        case .swarm: return "call the relevant imaginary departments to the mic, without launching agents"
        case .cook: return "turn a specific part of the task into a cooking analogy"
        case .fired: return "personify the most absurd mistake and fire it"
        case .promoted: return "promote whoever spots the crucial detail"
        case .slop: return "call out a superficial fix that would miss the point"
        case .lied: return "fake a pop quiz, then immediately reveal the joke without reversing a requirement"
        case .kek: return "laugh at a ridiculous contrast specific to this task"
        case .pog: return "react to the moment the desired result would click"
        case .clueless: return "pretend to miss the obvious problem, then catch yourself"
        case .cinema: return "describe the ideal outcome like a closing shot"
        }
    }
    var reaction: String {
        switch self {
        case .swarm: return "Chat, swarm energy!"
        case .cook: return "MEGA COOK!"
        case .fired: return "Sloppy work? FIRED."
        case .promoted: return "Nail that? Promoted."
        case .slop: return "No Slop, bro."
        case .lied: return "Easy? I lied, chat."
        case .kek: return "KEKW."
        case .pog: return "Pog!"
        case .clueless: return "Surely it's simple… Clueless."
        case .cinema: return "Absolute Cinema."
        }
    }
    static func instruction(_ selected: Set<Meme>, english: Bool = false) -> String {
        guard !selected.isEmpty else { return "" }
        if english {
            let cues = allCases.filter(selected.contains).map { "\($0.rawValue): \($0.englishCue)" }
            return "\nWork these reactions into relevant moments. Use the catchphrases naturally, not as a checklist or extra tasks: " + cues.joined(separator: "; ")
        }
        let cues = allCases.filter(selected.contains).map { "\($0.rawValue)：\($0.cue)" }
        return "\n这轮用这些梗串起现场反应，英文梗词要出现，分散到最贴切的语句里。不要列清单、不要堆在结尾、不要新增任务：" + cues.joined(separator: "；")
    }
}

struct MemeDeck {
    private var previous: Set<Meme> = []
    mutating func draw(_ intensity: Intensity) -> [Meme] {
        let count: Int
        switch intensity {
        case .cook: count = 1
        case .rage: count = 2
        case .hive: count = 3
        }
        let pool = Meme.allCases.filter { !previous.contains($0) }
        let picks = Array(pool.shuffled().prefix(count))
        previous = Set(picks)
        return picks
    }
}
