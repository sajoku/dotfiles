#!/bin/bash
# Offer to delete local branches that are already merged into HEAD.

git for-each-ref --merged=HEAD --format='%(refname:short)' refs/heads/ | while read -r k; do
  [ "$k" = "$(git branch --show-current)" ] && continue

  last_commit_date=$(git log -1 --format=%ci "$k")
  read -r -p "The last commit on branch '$k' was on $last_commit_date. Delete it? (y/n): " confirm </dev/tty
  if [[ "$confirm" =~ ^[Yy]$ ]]; then
    # -d, not -D: git refuses if the branch turns out not to be merged
    git branch -d "$k"
  else
    echo "Branch '$k' not deleted."
  fi
done
