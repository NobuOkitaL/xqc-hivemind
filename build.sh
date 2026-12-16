#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d "${TMPDIR%/}/xqcify.XXXXXXXX")
swiftc Memes.swift RewriteAPI.swift APITests.swift -o "$work/api-tests"
"$work/api-tests"
swiftc Engine.swift Tests.swift -o "$work/tests"
"$work/tests"
sources=(App.swift Editor.swift DraftEditor.swift Engine.swift APISettings.swift RewriteAPI.swift Memes.swift)
swiftc -D EDITOR_TEST "${sources[@]}" EditorTests.swift -o "$work/editor-tests"
"$work/editor-tests"
bundle=${1:-$work/xQc Hivemind.app}
echo "构建位置：$bundle"
if [[ -e "$bundle" ]]; then echo "输出已存在，请指定新的 .app 路径"; exit 1; fi
app="$bundle/Contents"
mkdir -p "$app/MacOS" "$app/Resources" "$work/Icon.iconset"
swift Icon.swift "$work/Icon.iconset"
iconutil -c icns "$work/Icon.iconset" -o "$app/Resources/Icon.icns"
cp Info.plist "$app/"
cp Scenes.json LICENSE "$app/Resources/"
swiftc -O -target arm64-apple-macosx14 "${sources[@]}" -o "$app/MacOS/xQc Hivemind"
codesign --force --sign - "$bundle"
codesign --verify --strict --verbose "$bundle"
"$app/MacOS/xQc Hivemind" --smoke-test
