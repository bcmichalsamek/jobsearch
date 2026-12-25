#!/usr/bin/env bash
# Upload jobsearch project to GitHub
# This script pushes the main branch to the GitHub remote

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

# Check if git remote exists
if ! git remote -v | grep -q '^github '; then
  echo "ERROR: No GitHub remote found."
  echo "Add it first with: git remote add github https://github.com/bcmichalsamek/jobsearch.git"
  exit 1
fi

echo "Pushing main branch to GitHub..."

# Check current branch
CURRENT_BRANCH=$(git branch --show-current)
echo "Current branch: $CURRENT_BRANCH"

# Push to GitHub
git push github main

if [ $? -eq 0 ]; then
  echo "Successfully pushed main branch to GitHub!"
else
  echo "ERROR: Failed to push to GitHub."
  exit 1
fi
