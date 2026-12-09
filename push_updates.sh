
#!/usr/bin/env bash
set -Eeuo pipefail

# Always print messages to terminal
msg() {
    printf '\n%s\n' "$1"
}

msg "================================"
msg "🚀 Push Script is Starting..."
msg "================================"

# Find Git repository
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

msg "📂 Repository: $repo_root"

# Check for changes
if [[ -z "$(git status --porcelain)" ]]; then
    msg "ℹ️ No changes detected."
    msg "✅ Nothing to commit or push."
    exit 0
fi

msg "📦 Changes detected."
msg "➕ Adding files..."

git add .

commit_time="$(date '+%m/%d/%Y %-I:%M %p')"

msg "📝 Creating commit..."
git commit -m "update ${commit_time}"

msg "⬆️ Pushing to GitHub..."
git push -u origin HEAD

msg "================================"
msg "✅ Successfully committed and pushed!"
msg "================================"

