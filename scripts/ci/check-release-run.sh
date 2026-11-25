#!/usr/bin/env bash
# Check that a run ID is a Release run of this repository's main branch, so its
# artifacts can be trusted. Prints the commit it built.
#
#   scripts/ci/check-release-run.sh <run-id>     (needs GH_TOKEN, GITHUB_REPOSITORY)
set -euo pipefail

run=${1:?usage: check-release-run.sh <run-id>}
[[ $run =~ ^[0-9]+$ ]] || { echo "::error::run_id must be a number" >&2; exit 1; }
IFS=$'\t' read -r path branch repo event sha < <(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run" \
  --jq '[.path, .head_branch, .head_repository.full_name, .event, .head_sha] | @tsv')
[[ ${path%%@*} == .github/workflows/release.yml && $branch == main && $repo == "$GITHUB_REPOSITORY" \
   && ( $event == push || $event == workflow_dispatch ) ]] \
  || { echo "::error::run $run is not a Release run on main" >&2; exit 1; }
echo "$sha"
