#!/usr/bin/env bash
# Repository-wide checks, side by side. Needs `npm ci`.
# ESLint, Prettier and the OpenAPI validator look at the files changed since fetch-base.sh's commit.
set -euo pipefail
cd "$(dirname "$0")/../.."

base=$(.github/ci/fetch-base.sh)

# changed <pathspec>... : NUL-separated changed files that still exist
changed() { git diff -z --name-only --diff-filter=ACMR "$base" HEAD -- "$@"; }

migrations() { (cd backend && node scripts/check-migration-duplicates.js); }
skills() { scripts/sync-skills.sh --check; }
setup_sh() { sh scripts/check-setup-sh.sh; }
eslint() { changed '*.ts' '*.tsx' '*.js' '*.jsx' '*.mjs' '*.cjs' | xargs -0 -r npx eslint; }
prettier() { changed | xargs -0 -r npx prettier --check --ignore-unknown; }
openapi() {
  changed 'openapi/*.yaml' | xargs -0 -r -n 1 npx --yes @apidevtools/swagger-cli@4.0.4 validate
}
# The two backend unit tests that read docs and agent files, so they run on every change.
# The backend-unit job excludes them.
docs_tests() {
  (cd backend && npx vitest run tests/unit/prefer-request-jwt-claims-migration.test.ts \
    tests/unit/docs-map.test.ts)
}
typecheck() { npm run typecheck; }

logs=$(mktemp -d)
names=(migrations skills setup_sh eslint prettier openapi docs_tests typecheck)
pids=()
for name in "${names[@]}"; do
  (set -e; SECONDS=0; "$name"; echo "took ${SECONDS}s") >"$logs/$name" 2>&1 &
  pids+=($!)
done

failed=()
for i in "${!names[@]}"; do
  wait "${pids[$i]}" || failed+=("${names[$i]}")
  echo "::group::${names[$i]}"
  cat "$logs/${names[$i]}"
  echo "::endgroup::"
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "Failed: ${failed[*]}"
  exit 1
fi
