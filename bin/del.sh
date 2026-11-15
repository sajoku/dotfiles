#!/bin/bash
# Offer to delete local branches with no commits in the last 2 months.
# Uses -D because stale branches are often unmerged; you confirm each one.

git for-each-ref --format='%(refname:short)' refs/heads/ | while read -r k; do
  [ "$k" = "$(git branch --show-current)" ] && continue

  if [ -z "$(git log -1 --since='2 months ago' -s "$k")" ]; then
    last_commit_date=$(git log -1 --format=%ci "$k")
    read -r -p "The last commit on branch '$k' was on $last_commit_date. Delete it? (y/n): " confirm </dev/tty
    if [[ "$confirm" =~ ^[Yy]$ ]]; then
      git branch -D "$k"
    else
      echo "Branch '$k' not deleted."
    fi
  fi
done
