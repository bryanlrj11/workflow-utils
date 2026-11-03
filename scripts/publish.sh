#!/usr/bin/env bash
# Commit the job's reports/* into the source repository (key in $DEPLOY_KEY, write access).
# Only these files are taken, because the checkout holds more than the job wrote.
# Usage: publish.sh <owner/repo> <reports dir>
set -uo pipefail
repo=$1 reports=$(realpath "$2")

key=$(mktemp)
dir=$(mktemp -d)
trap 'rm -rf "$key" "$dir"' EXIT
printf '%s\n' "$DEPLOY_KEY" | tr -d '\015' > "$key"
chmod 600 "$key"
export GIT_SSH_COMMAND="ssh -i $key -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o LogLevel=ERROR"

(
  git clone --quiet --depth 1 --filter=blob:none --no-checkout "git@github.com:$repo.git" "$dir"
  cd "$dir"
  git config user.name "runner"
  git config user.email "runner@users.noreply.github.com"
  git sparse-checkout set --no-cone /reports/
  git checkout --quiet
  for f in fixtures_sg.csv fixtures_sg_calendar.csv fixtures_sg_predictions.csv fixtures_sg_predictions.npz \
           fixtures_sg_predictions.why.json player_importance.json prediction_log.csv refresh_status.json; do
    [ -f "$reports/$f" ] && cp "$reports/$f" "reports/$f"
  done
  mkdir -p reports/shadow
  cp -n "$reports"/shadow/* reports/shadow/ 2>/dev/null || true
  git add reports
  git diff --cached --quiet && exit 0
  git commit --quiet -m "Refresh predictions (cloud)"
  # a push from the home PC can land first: rebase onto it and retry
  for _ in 1 2 3; do
    git push --quiet origin HEAD:main && exit 0
    git pull --quiet --rebase origin main || true
    sleep $((RANDOM % 10 + 1))
  done
  exit 1
) >/dev/null 2>&1 && echo "reports published" || { echo "reports not published"; exit 1; }
