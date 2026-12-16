<div align="center">

# xQc Hivemind

[English](README.md) · **简体中文**

**把一句需求，改写成一场直播。**

原生 macOS 提示词改写工具。三档直播语气，可离线使用，也能接入自己的 API。

[**下载 macOS 版 ↓**](https://github.com/NobuOkitaL/xqc-hivemind/releases/latest/download/xQc-Hivemind.dmg) · [版本记录](https://github.com/NobuOkitaL/xqc-hivemind/releases) · [从源码构建](#从源码构建) · [MIT](LICENSE)

macOS 14+ · Apple Silicon · SwiftUI + AppKit

</div>

> **你写：** 把保存按钮往右挪，取消按钮别动。
>
> **Hivemind：** Okay，按钮组，往右挪，往右——WAIT，谁让你把取消也拖过去了？我说的是保存。取消给我原地站好，保存去右边。就这两个家伙，别给我排个队形出来，chat。

![xQc Hivemind 的原生 Mac 窗口：输入首页优化需求，选择 Hivemind，预览本地扩写结果](assets/hivemind.png)

截图展示的是本地扩写结果。3.1 版界面为简体中文，支持改写中英文提示词。

这是一个独立的 Mac 应用，不需要安装编辑器插件。它只改写提示词，不执行原稿里的任务，也不会替你按下发送键。

## 第一次开麦

1. [下载 DMG](https://github.com/NobuOkitaL/xqc-hivemind/releases/latest/download/xQc-Hivemind.dmg)，打开后把 **xQc Hivemind** 拖进 **Applications（应用程序）**。
2. 第一次打开会弹出 API 设置。想先试试？点「取消」，粘贴一句需求，点「本地扩写」。
3. 想让模型根据上下文发挥？填好 API，选一个档位，按 **⌘ Return**。不满意就再按一次，每次都从原稿开始。
4. 检查结果，按 **⇧⌘C** 复制。数字、否定条件、命令和代码尤其值得再看一眼。

发布包使用本地临时签名，未经 Apple 公证。若 macOS 拦截，先核对 [Release](https://github.com/NobuOkitaL/xqc-hivemind/releases/latest) 中的 SHA-256；确认信任后可按 [Apple 的说明](https://support.apple.com/zh-cn/102445) 单独允许打开，或自行编译。

## 选强度，梗随机

| 档位 | AI 改写的语气 | 每轮抽梗 |
| --- | --- | ---: |
| **Chill** | 跟队友随口解释，用一个比喻讲清楚 | 1 |
| **Rage** | 重演卡住的那一秒，现场喊停，点名负责的部门 | 2 |
| **Hivemind** | 全公司连麦，越说越离谱，最后撤回玩笑、保留需求 | 3 |

十个梗自动轮换，相邻两轮不会抽到同一个梗。`Swarm` 是台词，应用不会因此启动代理或并行跑任务。

- **本地扩写**：23 组中文场景和基础英文规则，无需密钥，不联网。换行会被压平，更适合短文本。
- **AI 改写**：英文原稿使用全英文指令，中文原稿允许夹少量英文梗。混合文本按主要语言判断，识别时尽量忽略代码和引号里的标签。检测到中英文错位时，会用同一份原稿和同一组梗**额外请求一次**，可能产生额外费用。再次不匹配就提示错误。

两种模式的输入上限都是 6,000 个 UTF-16 代码单元。拖动输入框下方的横条调整高度，双击恢复默认比例。

## 在其他应用里使用

选中文字，按 **⌃⇧X** 把它带进预览窗口。改写后，支持写回的应用会显示「替换原选区」。如果焦点、选区位置或文字变了，应用会拒绝写回，改用复制粘贴即可。

跨应用读取和替换需要在「系统设置 → 隐私与安全性 → 辅助功能」中允许 xQc Hivemind。只用粘贴和复制不需要这项权限。

| 快捷键 | 操作 |
| --- | --- |
| `⌃⇧X` | 读取其他应用的选区；快捷键被占用时尝试 `⌃⇧F9` |
| `⇧⌘V` | 用剪贴板文字替换整份原稿；普通粘贴用 `⌘V` |
| `⌘ Return` | AI 改写 / 换一版 |
| `Esc` | 取消正在进行的 AI 请求 |
| `⇧⌘C` | 复制结果 |
| `⌘,` | API 设置 |
| `⌘0` | 重新显示主窗口 |

关闭窗口后仍可通过菜单栏闪电图标打开。完全退出用 `⌘Q`。

## API 与隐私

支持使用 Bearer 密钥的 **OpenAI 兼容 Chat Completions** 接口。默认预填：

| 字段 | 值 |
| --- | --- |
| API 地址 | `https://api.deepseek.com/chat/completions` |
| 模型 ID | `deepseek-flash` |
| API Key | 在应用的安全输入框填写自己的密钥 |

也可以使用其他服务商。建议直接填写完整接口地址；仅填域名时自动补 `/v1/chat/completions`。远程接口必须使用 HTTPS，不跟随重定向。

- 密钥按接口地址存入 macOS 钥匙串；地址和模型 ID 存在本机偏好设置中。安装包不附带密钥。
- 选中文字、打开设置和保存配置不会触发 API 请求。只有主动使用 AI 改写才会把原稿、风格指令和随机梗发送给配置的服务商。请勿提交包含密钥或敏感信息的原稿。
- 应用不保存改写历史。复制后的内容由系统剪贴板管理；AI 请求的计费和数据保留规则取决于服务商。

## 从源码构建

需要 Apple Silicon Mac、可用的 macOS SDK 和 Swift 编译器（Xcode 或 Command Line Tools）。没有第三方运行时依赖，不需要 API Key。

```bash
git clone https://github.com/NobuOkitaL/xqc-hivemind.git
cd xqc-hivemind
bash build.sh "$PWD/xQc Hivemind.app"
open "xQc Hivemind.app"
```

构建脚本先运行模拟 API、语言纠正、随机抽梗、本地扩写和原生编辑器测试，再生成图标、编译、签名并进行启动检查。编辑器测试需要图形登录会话。脚本不会覆盖已有的 `.app`，重复构建可直接运行 `bash build.sh`，终端会打印临时输出路径。

想加梗？从 [`Memes.swift`](Memes.swift) 开始。调整中英文改写规则看 [`RewriteAPI.swift`](RewriteAPI.swift)，离线场景在 [`Scenes.json`](Scenes.json)。提交问题时请使用脱敏样例，不要附上 API Key。

## 许可

[MIT License](LICENSE)。这是一个非官方趣味项目，与 xQc 或模型服务商无隶属或代言关系。
