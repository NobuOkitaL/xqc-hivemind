<div align="center">

# xQc Hivemind

**English** · [简体中文](README.zh-CN.md)

**Turn a one-line prompt into a live mic moment.**

A native Mac app that rewrites prompts with three levels of streamer chaos. Run it offline or bring your own API key.

[**Download for Mac ↓**](https://github.com/NobuOkitaL/xqc-hivemind/releases/latest/download/xQc-Hivemind.dmg) · [Releases](https://github.com/NobuOkitaL/xqc-hivemind/releases) · [Build from source](#build-from-source) · [MIT](LICENSE)

macOS 14+ · Apple Silicon · SwiftUI + AppKit

</div>

> **You:** Move the Save button to the right. Leave Cancel alone.
>
> **Hivemind:** Okay, button guys, slide it right, right, WAIT. Why is Cancel coming along for the ride? I said Save. Cancel stays parked. Just Save goes right, chat.

![English preview of xQc Hivemind rewriting a homepage performance prompt offline](assets/hivemind-en.png)

*The rewrite above was generated offline. The interface labels have been translated for this preview. Version 3.1 ships with a Simplified Chinese interface and supports English and Chinese prompts.*

Hivemind runs on its own. No editor plugin required. It rewrites your instructions without executing them or pressing Send for you.

## First run

1. [Download the DMG](https://github.com/NobuOkitaL/xqc-hivemind/releases/latest/download/xQc-Hivemind.dmg), open it, and drag **xQc Hivemind** into **Applications**.
2. To try it without a key, click **取消** (Cancel) in the setup window. Paste a draft and click **本地扩写** (Rewrite offline).
3. For an AI rewrite, open settings with **⌘,**, enter your API details, and click **保存** (Save). Pick an intensity and press **⌘ Return**. Press it again for another take on the original draft.
4. Check the result, especially numbers, negative constraints, commands, and code. Press **⇧⌘C** to copy it.

The app is ad hoc signed, not notarized by Apple. If macOS blocks it, check the SHA-256 checksum on the [release page](https://github.com/NobuOkitaL/xqc-hivemind/releases/latest). If you trust the download, follow [Apple’s instructions](https://support.apple.com/en-us/102445) to allow this app, or build it yourself.

## Pick the intensity. The memes pick themselves.

| Mode | How the AI sounds | Memes per take |
| --- | --- | ---: |
| **Chill** | A teammate on voice chat with one oddly specific analogy | 1 |
| **Rage** | Replays the exact moment things go wrong and calls out the department responsible | 2 |
| **Hivemind** | Gets the whole imaginary company on the call, then walks back the joke, not the requirements | 3 |

The app draws from ten memes and skips the ones it used on the previous take. “Swarm” is a line in the script. Hivemind doesn’t launch agents or run tasks in parallel.

- **Offline:** 23 Chinese scenario sets and basic English rules. No network or key required. Best for short drafts because line breaks are flattened.
- **AI:** English drafts get English-only instructions. Chinese drafts can include short English catchphrases. For mixed drafts, the app estimates the main language while ignoring code and quoted labels where possible. If it detects an English/Chinese mismatch, it retries **once** with the same draft and memes. That extra request may incur a charge. A second mismatch produces an error.

Both modes accept up to 6,000 UTF-16 code units. Drag the divider below the input to resize the panes, or double-click it to reset the split.

## Rewrite text from another app

Select text and press **⌃⇧X** to bring it into Hivemind. If the other app supports writing back, click **替换原选区** (Replace selection) after reviewing the result. If the focused field, selection range, or original text has changed, Hivemind refuses the replacement. You can still copy and paste.

To use this shortcut, allow xQc Hivemind in **System Settings → Privacy & Security → Accessibility**. You don’t need that permission for manual copy and paste.

| Shortcut | Action |
| --- | --- |
| `⌃⇧X` | Read selected text from another app. If unavailable, the app tries `⌃⇧F9` |
| `⇧⌘V` | Replace the entire draft with clipboard text. Use `⌘V` for a normal paste |
| `⌘ Return` | Rewrite with AI or generate another take |
| `Esc` | Cancel the current AI request |
| `⇧⌘C` | Copy the result |
| `⌘,` | Open API settings |
| `⌘0` | Show the main window |

Closing the window leaves the lightning bolt in the menu bar. Press `⌘Q` to quit.

## API and privacy

Use an **OpenAI-compatible Chat Completions** endpoint with Bearer authentication. The setup window starts with these values:

| Field | Value |
| --- | --- |
| API address | `https://api.deepseek.com/chat/completions` |
| Model ID | `deepseek-flash` |
| API key | Enter your own key in the secure field |

For other providers, enter the full endpoint if possible. If you supply just a domain, Hivemind appends `/v1/chat/completions`. Remote endpoints require HTTPS. The app does not follow redirects.

- Keys are stored per endpoint in macOS Keychain. The endpoint and model ID are stored in local preferences. The installer contains no API key.
- Reading a selection, opening settings, and saving a configuration make no API calls. Only an AI rewrite sends your draft, style instructions, and randomly chosen memes to your provider. Keep credentials and sensitive material out of drafts.
- Hivemind keeps no rewrite history. The system clipboard handles copied text. Your provider’s billing and data retention policies apply to AI requests.

## Build from source

Use an Apple Silicon Mac with the macOS SDK and Swift compiler from Xcode or Command Line Tools. No third-party runtime dependencies or API key are required.

```bash
git clone https://github.com/NobuOkitaL/xqc-hivemind.git
cd xqc-hivemind
bash build.sh "$PWD/xQc Hivemind.app"
open "xQc Hivemind.app"
```

The script runs mock API, language correction, meme selection, offline rewrite, and native editor tests. It then builds the icon and app, signs the bundle, and checks that it launches. Editor tests need a graphical login session. The script won’t overwrite an existing `.app`. For repeat builds, run `bash build.sh` and use the temporary output path it prints.

Adding a meme? Start with [`Memes.swift`](Memes.swift). The bilingual AI prompts live in [`RewriteAPI.swift`](RewriteAPI.swift), and offline scenarios live in [`Scenes.json`](Scenes.json). Use sanitized examples in bug reports and never include your API key.

## License

[MIT License](LICENSE). This is an unofficial fan project, not affiliated with or endorsed by xQc or any model provider.
