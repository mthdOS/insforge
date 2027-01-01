#!/usr/bin/env bash
# Fetches the first parent of HEAD and prints its commit ID. On a pull request HEAD is the merge
# commit, so that is the base branch; on main it is the previous commit.
# One more shallow fetch is enough for `git diff`.
set -euo pipefail
base=$(git cat-file commit HEAD | awk '/^parent/ { print $2; exit }')
git fetch --quiet --no-tags --depth=1 origin "$base"
echo "$base"
