#!/usr/bin/env bash
# Publish only validated data on top of the exact snapshot read before research.
# A concurrent change (including a late Dot delivery) always wins. No forced update or orphan branch.
set -euo pipefail
src=$1
msg=$2
branch=${LIVE_BRANCH:?}
base=${LIVE_BASE_SHA:?}
[[ "$branch" == briefing-live && "$base" =~ ^[0-9a-f]{40}$ ]]
if [[ -n "${GH_TOKEN:-}" ]]; then
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=credential.https://github.com.helper
  export GIT_CONFIG_VALUE_0='!gh auth git-credential'
fi
git fetch -q --depth=1 origin "refs/heads/$branch"
if [[ "$(git rev-parse FETCH_HEAD)" != "$base" ]]; then
  echo 'Live data changed since research. Keeping the newer snapshot.' >&2
  exit 1
fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export GIT_INDEX_FILE="$work/index"
# Preserve Dot and every other data file, including on failure or no new information.
git read-tree "$base"
files=(refresh-status.json)
if [[ -f "$src/daily-briefing.json" ]]; then
  git show "$base:daily-briefing.json" > "$work/previous.json"
  node - "$work/previous.json" "$src/daily-briefing.json" <<'JS'
const [previous, next] = process.argv.slice(2).map(p=>JSON.parse(require('node:fs').readFileSync(p)));
if (!(Date.parse(next.generatedAt) > Date.parse(previous.generatedAt))) throw Error('Edition did not advance');
JS
  files+=(daily-briefing.json)
fi
for file in "${files[@]}"; do
  blob=$(git hash-object -w -- "$src/$file")
  git update-index --add --cacheinfo "100644,$blob,$file"
done
built=$(git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
  commit-tree "$(git write-tree)" -p "$base" -m "$msg")
git push -q origin "$built:refs/heads/$branch"
remote=$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1)
[[ "$remote" == "$built" ]] || { echo 'Cannot confirm the published revision' >&2; exit 1; }
echo "published $built to $branch"
