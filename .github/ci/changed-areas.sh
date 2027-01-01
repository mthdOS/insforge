#!/usr/bin/env bash
# Prints which test areas the checked-out commit needs, as `backend=` and `frontend=` lines.
# A path that no rule below names runs everything.
set -euo pipefail

backend=false
frontend=false

if [ "${GITHUB_EVENT_NAME:-}" != pull_request ]; then
  backend=true
  frontend=true
else
  base=$("$(dirname "$0")/fetch-base.sh")
  git diff --name-only "$base" HEAD >&2
  while IFS= read -r -d '' file; do
    case "$file" in
      # Every workspace's dependencies reach every job.
      package.json | */package.json) backend=true frontend=true ;;
      .github/ci/* | .github/workflows/ci.yml) backend=true frontend=true ;;
      # Only `checks` reads these, and it always runs.
      *.md | docs/* | assets/* | examples/* | openapi/* | .github/* | \
        .agents/* | .claude/* | .codex/*) ;;
      backend/* | functions/* | deploy/*) backend=true ;;
      frontend/* | packages/dashboard/* | packages/ui/*) frontend=true ;;
      *) backend=true frontend=true ;;
    esac
  done < <(git diff -z --name-only --no-renames "$base" HEAD)
fi

echo "backend=$backend"
echo "frontend=$frontend"
