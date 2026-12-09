echo "Push Script is Starting "
#!/usr/bin/env bash
set -euo pipefail

# Move to the Git repository root
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

# Check for changes (including untracked files)
if [[ -z "$(git status --porcelain)" ]]; then
    echo "No changes detected. Nothing to commit or push."
    exit 0
fi

echo "changes detected."

# Stage all changes
git add .

# Generate current date and time
commit_time="$(date '+%m/%d/%Y %-I:%M %p')"

# Commit and push
git commit -m "update ${commit_time}"
git push -u origin HEAD

echo "Successfully committed and pushed!"

