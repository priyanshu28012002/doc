#!/usr/bin/env bash
set -euo pipefail

# Run this script from anywhere inside your Git repository.
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

git add .

commit_time="$(date '+%m/%d/%Y %-I:%M %p')"
git commit -m "update ${commit_time}"

git push -u origin HEAD
