#!/usr/bin/env bash
# The predict job's carried-over state (encrypted by the job itself). The newest successful run's artifact `state`;
# when there is none (artifacts expire after 90 days) the seed asset of the release `state-seed`.
# Usage: state.sh restore <dest>        (needs GH_TOKEN)
set -uo pipefail
dest=$2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# the newest successful run that kept a state (a run the gate skipped ends "success" with no artifact)
id=""
for r in $(gh run list --workflow predict.yml --status success --limit 40 --json databaseId -q '.[].databaseId' 2>/dev/null); do
  if [ "$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$r/artifacts" -q '[.artifacts[] | select(.name == "state" and .expired == false)] | length' 2>/dev/null)" = "1" ]; then
    id=$r; break
  fi
done
if [ -n "$id" ] && gh run download "$id" -n state -D "$tmp" >/dev/null 2>&1 && [ -f "$tmp/state.bin" ]; then
  mv "$tmp/state.bin" "$dest"
  echo "state from run $id"
elif gh release download state-seed -p state.bin -D "$tmp" >/dev/null 2>&1 && [ -f "$tmp/state.bin" ]; then
  mv "$tmp/state.bin" "$dest"
  echo "state from the seed release"
else
  echo "no state to restore"
  exit 1
fi
