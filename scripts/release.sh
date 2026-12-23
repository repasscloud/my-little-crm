#!/usr/bin/env zsh
# Local releases now use `frk release` (flutter-release-kit):
#
#   frk release v1.2.0 android --no-bump      signed APK + AAB into dist/v1.2.0/, + tag
#   frk release v1.2.0 android web --no-bump  several targets
#
# --no-bump keeps the build number, so it matches lib/core/app_version.dart.
#
# frk runs analyze and tests, signs and writes dist/, commits and tags; it never pushes.
# See https://github.com/repasscloud/flutter-release-kit/blob/main/doc/RELEASING.md
# and docs/ANDROID-RELEASE.md.
#
# This script keeps only the CI path:
#
#   scripts/release.sh --trigger        publish the FULL release from CI: switch to main,
#                                       pull, and push an empty "release" commit, which
#                                       starts .github/workflows/release.yml (Android, macOS
#                                       and Windows). No local build. Asks before pushing.
#   scripts/release.sh --trigger --yes  ...without asking

set -euo pipefail
cd "${0:A:h}/.."

publish=false
draft=false
aab=false
trigger=false
yes=false
for arg in "$@"; do
  case $arg in
    --publish|--draft|--aab) print -u2 "error: $arg moved to frk: frk release vX.Y.Z android --no-bump (see --help)"; exit 2 ;;
    --trigger) trigger=true ;;
    --yes|-y) yes=true ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) print -u2 "error: unknown option $arg (try --help)"; exit 2 ;;
  esac
done
$draft && ! $publish && { print -u2 "error: --draft only makes sense with --publish"; exit 2; }
$trigger && { $publish || $draft || $aab; } &&
  { print -u2 "error: --trigger releases from CI; it can't be combined with --publish, --draft or --aab"; exit 2; }
$yes && ! $trigger && { print -u2 "error: --yes only makes sense with --trigger"; exit 2; }

die() { print -u2 "error: $*"; exit 1; }
step() { print "\n== $* =="; }

# --trigger: the same as
#   git checkout main && git pull && git commit --allow-empty -m release && git push origin main
# with checks that stop BEFORE anything is pushed.
if $trigger; then
  [[ -z $(git status --porcelain --untracked-files=no) ]] ||
    die "uncommitted changes; commit or stash them first (they would be carried onto main)"

  step "Updating main"
  git checkout main
  git pull --ff-only origin main || die "main could not be fast-forwarded to origin/main; sort that out first"

  version_line=$(grep -m1 '^version:' pubspec.yaml) || die "no version: line in pubspec.yaml"
  full_version=${${version_line#version:}// /}
  version=${full_version%%+*}
  [[ ${full_version#*+} != $full_version ]] || die "pubspec.yaml version needs a build number, e.g. $version+1"
  tag="v$version"

  step "Checking $tag can be released"
  [[ $(git log -1 --format=%s) != [Rr]elease ]] ||
    die "main is already on a 'release' commit; check the Release run in GitHub Actions"
  grep -q "^## \[$version\]" CHANGELOG.md || die "CHANGELOG.md on main has no '## [$version]' section"
  [[ -z $(git ls-remote --tags origin "refs/tags/$tag") ]] ||
    die "tag $tag already exists on origin; bump the version in pubspec.yaml"
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh release view "$tag" >/dev/null 2>&1 && die "release $tag already exists; bump the version in pubspec.yaml"
  else
    print "(gh not available or not logged in; skipped the GitHub release check, the tag check passed)"
  fi
  print "OK: My Little CRM $version (pubspec $full_version) at $(git log -1 --format='%h %s')"

  if ! $yes; then
    [[ -t 0 ]] || die "not a terminal; pass --yes to push without asking"
    read -r "answer?Push an empty 'release' commit to origin/main and publish $tag? [y/N] "
    [[ $answer == [yY] || $answer == [yY][eE][sS] ]] || { print "Cancelled; nothing was committed or pushed."; exit 1; }
  fi

  step "Triggering the release workflow"
  git commit --allow-empty -m release
  if ! git push origin main; then
    git reset -q --soft HEAD~1
    die "push failed; the local 'release' commit was undone, nothing was published"
  fi
  print "\nPushed. GitHub Actions is now building and publishing $tag:"
  print "  https://github.com/repasscloud/my-little-crm/actions/workflows/release.yml"
  exit 0
fi

print -u2 "Local builds moved to frk. Use, for example:  frk release v$(grep -m1 '^version:' pubspec.yaml | sed 's/version:[[:space:]]*//; s/+.*//') android --no-bump"
print -u2 "(scripts/release.sh --trigger still starts the CI release.)"
exit 2
