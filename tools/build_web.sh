#!/bin/sh
# Builds the web app (ADR 0014) into build/web: GameCore compiled to WebAssembly through
# WebBridge, the page in web/, and the content JSON, sprite sheets and Scenes from Content/.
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
cp -R Content/scenes "$OUT/content/scenes"
# The page asks for this list to load every content file.
(cd Content && ls *.json) | awk 'BEGIN { printf "[" } { printf "%s\"%s\"", (NR > 1 ? "," : ""), $0 } END { print "]" }' > "$OUT/content/files.json"
touch "$OUT/.nojekyll"

# Cache-busting: GitHub Pages lets browsers keep files for 10 minutes, so after a deploy a
# player could mix new scripts with an old engine. Every URL gets "?v=<hash of the build>":
# index.html names the stylesheet and main.js with it, each module imports the others with
# it, and js/version.js reads it back for the engine, content and art.
VERSION=$(cd "$OUT" && find . -type f ! -name index.html | LC_ALL=C sort | xargs cat | cksum | cut -d' ' -f1)
perl -pi -e "s{href=\"style\.css\"}{href=\"style.css?v=$VERSION\"}; s{src=\"js/main\.js\"}{src=\"js/main.js?v=$VERSION\"}" "$OUT/index.html"
perl -pi -e "s{(from \"\./[\w-]+\.js)\"}{\$1?v=$VERSION\"}g" "$OUT"/js/*.js
echo "Built $OUT, version $VERSION ($(du -sh "$OUT" | cut -f1)). Serve it with: node tools/serve_web.mjs"
