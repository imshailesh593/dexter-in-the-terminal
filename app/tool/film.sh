#!/bin/bash
# tool/film.sh reel-id take.json out-folder   films a reel from the real app, no simulator needed (macOS)
cd "$(dirname "$0")/.."; mkdir -p "$3"
ICONS=$(find ~/.pub-cache/hosted/pub.dev/cupertino_icons-*/assets -name CupertinoIcons.ttf | tail -1); export ICONS REEL="$1" TAKE="$2" OUT="$3" PARTS=${PARTS:-5}
flutter test --name warm test/film_test.dart >/dev/null 2>&1 # compile once, then run the parts together
for p in $(seq 0 $((PARTS-1))); do PART=$p flutter test --no-pub test/film_test.dart 2>&1 | grep -E 'passed|failed|Exception' & done; wait
