#!/usr/bin/env bash
set -euo pipefail

echo "🚀 Push Script is Starting..."

# Move to the Git repository root
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

# Check for changes
if [[ -z "$(git status --porcelain)" ]]; then
    echo "ℹ️ No changes detected. Nothing to commit or push."
    exit 0
fi

echo "📦 Changes detected."

# Stage all changes
git add .

# Generate current date and time
commit_time="$(date '+%m/%d/%Y %-I:%M %p')"

echo "📝 Creating commit..."

# Commit and push
git commit -m "update ${commit_time}"

echo "⬆️ Pushing to GitHub..."
git push -u origin HEAD

echo "✅ Successfully committed and pushed!"

