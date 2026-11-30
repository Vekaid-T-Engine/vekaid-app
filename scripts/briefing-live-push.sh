#!/usr/bin/env bash
# Publish the files of a directory as the single tree of the `briefing-live` data branch.
# Used only by .github/workflows/briefing-refresh.yml (GITHUB_TOKEN with contents: write).
# The branch holds data only (daily-briefing.json, refresh-status.json); main is never modified.
# Each attempt rebuilds the commit on a fresh fetch of the branch (it is a snapshot, so no rebase), and
# the script exits non-zero unless the remote branch really points at the commit it built.
set -euo pipefail
src=$1; msg=$2; branch=${LIVE_BRANCH:-briefing-live}
work=$(mktemp -d)
git worktree add --detach "$work" HEAD >/dev/null
cd "$work"
for attempt in 1 2 3; do
  set +e; git ls-remote --exit-code --heads origin "$branch" >/dev/null 2>&1; exists=$?; set -e
  if [ "$exists" = 0 ]; then
    git fetch -q --depth=1 origin "$branch"            # failure aborts the script: never fall back to an orphan
    git checkout -q -B "$branch" FETCH_HEAD
  elif [ "$exists" = 2 ]; then
    git checkout -q --orphan "$branch"
  else
    echo "cannot query origin (attempt $attempt)"; sleep $((attempt*5)); continue
  fi
  git rm -rq --cached . 2>/dev/null || true
  find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
  cp "$src"/*.json .
  git add -A
  git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit -q --allow-empty -m "$msg"
  built=$(git rev-parse HEAD)
  if git push -q origin "$built:refs/heads/$branch"; then
    remote=$(git ls-remote --heads origin "$branch" | cut -f1)
    if [ "$remote" = "$built" ]; then echo "published $built to $branch"; exit 0; fi
    echo "remote branch is $remote, expected $built"
  fi
  sleep $((attempt*5))
done
echo "::error::could not publish to $branch after 3 attempts; nothing changed for readers"
exit 1
