#!/usr/bin/env bash
# Exercise the real publisher with a disposable local remote only.
set -euo pipefail
script="$(pwd)/scripts/briefing-live-push.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
git init -q --bare origin.git
git init -q -b briefing-live source
cd source
git remote add origin "file://$tmp/origin.git"
echo '{"generatedAt":"2026-12-27T06:00:00Z"}' >daily-briefing.json
echo '{"items":[]}' >dot-briefing.json
git add .
git -c user.name=test -c user.email=test@example.org commit -qm base
git push -q origin briefing-live
export LIVE_BASE_SHA=$(git rev-parse HEAD)
export LIVE_BRANCH=briefing-live
unset GH_TOKEN
mkdir ../publish
echo '{"outcome":"published"}' >../publish/refresh-status.json
cp daily-briefing.json ../publish/
if bash "$script" "$tmp/publish" stale 2>/dev/null; then exit 1; fi
echo '{"generatedAt":"2026-12-28T06:00:00Z"}' >../publish/daily-briefing.json
bash "$script" "$tmp/publish" actual
git fetch -q origin briefing-live
git show FETCH_HEAD:dot-briefing.json | cmp dot-briefing.json -
git show FETCH_HEAD:daily-briefing.json | cmp ../publish/daily-briefing.json -
if bash "$script" "$tmp/publish" race 2>/dev/null; then exit 1; fi
echo 'PASS: stale and concurrent writes refused, Dot intact'
