#!/bin/sh
# Builds the web app (ADR 0014) into build/web: GameCore compiled to WebAssembly through
# WebBridge, the page in web/, and the content JSON and sprite sheets from Content/.
# Needs swiftly's toolchain and the matching Wasm Swift SDK (see README).
set -eu
cd "$(dirname "$0")/.."
SWIFT="${SWIFT:-$HOME/.swiftly/bin/swift}"
SDK="${WASM_SDK:-swift-6.4.3-RELEASE_wasm}"
OUT=build/web

"$SWIFT" build --swift-sdk "$SDK" -c release --product DaoPackWeb --scratch-path .build-wasm
WASM=$(find .build-wasm -path '*release*' -name DaoPackWeb.wasm -newer Package.swift | head -n 1)
[ -n "$WASM" ] || WASM=$(find .build-wasm -name DaoPackWeb.wasm | head -n 1)

rm -rf "$OUT"
mkdir -p "$OUT/content"
cp -R web/. "$OUT/"
cp "$WASM" "$OUT/DaoPackWeb.wasm"
cp Content/*.json "$OUT/content/"
cp -R Content/sheets "$OUT/content/sheets"
# The page asks for this list to load every content file.
(cd Content && ls *.json) | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))' > "$OUT/content/files.json"
touch "$OUT/.nojekyll"
echo "Built $OUT ($(du -sh "$OUT" | cut -f1)). Serve it with: node tools/serve_web.mjs"
