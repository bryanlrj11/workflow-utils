#!/usr/bin/env bash
# The predict job's carried-over state (encrypted by the job itself). The newest successful run's artifact `state`;
# when there is none (artifacts expire after 90 days) the seed asset of the release `state-seed`.
# Usage: state.sh restore <dest>        (needs GH_TOKEN)
set -uo pipefail
dest=$2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

id=$(gh run list --workflow predict.yml --status success --limit 1 --json databaseId -q '.[0].databaseId' 2>/dev/null || true)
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
