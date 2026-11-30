#!/usr/bin/env bash
# Publish the files of a directory as the single tree of the `briefing-live` data branch.
# Used only by .github/workflows/briefing-refresh.yml (GITHUB_TOKEN with contents: write).
# The branch holds data only (daily-briefing.json, refresh-status.json); main is never modified.
set -euo pipefail
src=$1; msg=$2; branch=${LIVE_BRANCH:-briefing-live}
work=$(mktemp -d)
git worktree add --detach "$work" HEAD >/dev/null
cd "$work"
if git fetch --depth=1 origin "$branch" 2>/dev/null; then git checkout -q -B "$branch" FETCH_HEAD; else git checkout -q --orphan "$branch"; fi
git rm -rq --cached . 2>/dev/null || true
find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp "$src"/*.json .
git add -A
git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit -q -m "$msg"
for i in 1 2 3; do git push -q origin "HEAD:refs/heads/$branch" && break || { sleep $((i*3)); git fetch -q --depth=1 origin "$branch" && git rebase -q FETCH_HEAD || true; }; done
git log --oneline -1
