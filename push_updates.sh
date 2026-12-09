#!/usr/bin/env bash
set -Eeuo pipefail

# Find Git repository
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

# Check for changes
if [[ -z "$(git status --porcelain)" ]]; then
    exit 0
fi

git add .
commit_time="$(date '+%m/%d/%Y %-I:%M %p')"
git commit -m "update ${commit_time}"
git push -u origin HEAD


