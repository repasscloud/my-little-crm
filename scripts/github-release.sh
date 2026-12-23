#!/usr/bin/env zsh
# Publishes a release from this Mac: the GitHub release with the Android APK, the branded
# macOS DMG and zip, and the Windows installer and zip, then the Homebrew cask.
#
#   scripts/github-release.sh v1.2.0             do everything: check, upload, publish, Homebrew
#   scripts/github-release.sh v1.2.0 --draft     stop before publishing, to check the draft on GitHub
#   scripts/github-release.sh v1.2.0 --publish   publish that draft as it is, then update Homebrew
#   scripts/github-release.sh v1.2.0 --local     rehearse: collect and check the files, send nothing
#
# First run `frk release v1.2.0 android --no-bump` and push the tag. A macOS app and DMG
# already built for this version and build are reused; otherwise they are built, signed and
# notarized here. GitHub Actions builds the Windows files from the tag
# (windows-release.yml); this starts it, waits and downloads them to dist/v1.2.0/windows.
#
# If a run fails, fix the problem and run it again: an unpublished draft is reused.
# See docs/GITHUB-RELEASE.md.
set -euo pipefail

script=${0:A}   # inside a function, $0 is the function's name
cd "${script:h:h}"

repo=repasscloud/my-little-crm
tap_url=${MLC_TAP_URL:-git@github.com:repasscloud/homebrew-tap.git}
app="dist/macos/My Little CRM.app"

usage() { sed -n '5,8p' "$script" | sed 's/^# *//' >&2; exit 64; }
fail() { print -u2 "error: $1"; exit 1; }
step() { print "\n==> $1"; }

(( $# == 1 || $# == 2 )) || usage
tag=$1
mode=${2:---all}
[[ $tag =~ '^v[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "the version must look like v1.2.0, got '$tag'"
[[ $mode == (--all|--draft|--publish|--local) ]] || usage

version=${tag#v}
dist=dist/$tag
out=$dist/github   # exactly what is uploaded
windows=$dist/windows
winzip=my-little-crm-$version-windows-x64.zip
setup=my-little-crm-$version-windows-x64-setup.exe
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# "none", "draft" or "published". Any other GitHub error stops the script.
release_state() {
  local answer
  if answer=$(gh release view "$tag" --repo "$repo" --json isDraft --jq 'if .isDraft then "draft" else "published" end' 2>&1); then
    print -r -- "$answer"
  elif [[ $answer == *"release not found"* ]]; then
    print none
  else
    fail "cannot read the release from GitHub: $answer"
  fi
}

# Checks an app as people will get it: version, build, architecture, signature, notarization.
check_app() {
  local plist="$1/Contents/Info.plist"
  [[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$version" ]] || return 1
  [[ $(plutil -extract CFBundleVersion raw "$plist") == "$build" ]] || return 1
  [[ $(lipo -archs "$1/Contents/MacOS/My Little CRM") == arm64 ]] || return 1
  codesign --verify --deep --strict "$1" 2>/dev/null || return 1
  xcrun stapler validate -q "$1" >/dev/null 2>&1 || return 1
  spctl --assess --type execute "$1" 2>/dev/null || return 1
}

check_dmg() {
  local mount="$work/mount" ok=true
  codesign --verify --strict "$1" 2>/dev/null || return 1
  xcrun stapler validate -q "$1" >/dev/null 2>&1 || return 1
  spctl --assess --type open --context context:primary-signature "$1" 2>/dev/null || return 1
  mkdir -p "$mount"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mount" "$1" || return 1
  check_app "$mount/My Little CRM.app" || ok=false
  hdiutil detach -quiet "$mount" || hdiutil detach -quiet -force "$mount"
  [[ $ok == true ]]
}

windows_ready() {
  [[ -f $windows/$setup && -f $windows/$setup.sha256 && -f $windows/$winzip && -f $windows/$winzip.sha256 ]] &&
    (cd "$windows" && shasum -a 256 -c --quiet *.sha256)
}

# Starts the Windows build, waits for it and downloads its files.
build_windows() {
  local url run
  url=$(gh workflow run windows-release.yml --repo "$repo" --ref main -f tag="$tag")
  run=${url##*/}
  [[ $run == <-> ]] || fail "could not start the Windows build: $url"
  print "$url"
  gh run watch "$run" --repo "$repo" --exit-status --interval 20 >/dev/null || fail "the Windows build failed: $url"
  rm -rf "$windows"
  gh run download "$run" --repo "$repo" --name windows --dir "$windows"
  windows_ready || fail "the Windows files from $url are incomplete or damaged"
}

# The tap's CI must accept a zip for Apple silicon only, or it never promotes the cask.
clone_tap() {
  tap="$work/homebrew-tap"
  [[ ! -d $tap ]] || return 0   # --all checks it early, before publishing
  # A fresh clone, so nothing half-finished in a local checkout is pushed.
  git clone --quiet --depth 1 --branch dev "$tap_url" "$tap" || fail "cannot reach the dev branch of $tap_url"
  grep -q 'depends_on arch: :arm64' "$tap/validate.sh" ||
    fail "homebrew-tap's validate.sh on dev doesn't support Apple silicon-only casks yet; push that change first"
}

update_homebrew() {
  scripts/cask.sh "$version" "$(shasum -a 256 "$out/my-little-crm-$version-macos.zip" | awk '{print $1}')" \
    > "$tap/Casks/my-little-crm.rb"
  brew style "$tap/Casks/my-little-crm.rb"
  if [[ -z $(git -C "$tap" status --porcelain) ]]; then
    print "The cask is already on $version."
    return
  fi
  git -C "$tap" add Casks/my-little-crm.rb
  git -C "$tap" commit --quiet -m "update my-little-crm $tag"
  git -C "$tap" push --quiet origin dev
  print "Pushed to dev. The tap's CI checks it, then promotes it to main."
}

publish() {
  local name
  local -a assets
  assets=("$out"/*(N:t))
  (( $#assets )) || fail "$out is empty; run scripts/github-release.sh $tag --draft first"
  clone_tap

  step "Checking the files on GitHub"
  gh release view "$tag" --repo "$repo" --json assets --jq '.assets[] | "\(.name) \(.digest)"' | sort > "$work/uploaded"
  for name in $assets; do
    print -r -- "$name sha256:$(shasum -a 256 "$out/$name" | awk '{print $1}')"
  done | sort > "$work/expected"
  diff "$work/expected" "$work/uploaded" || fail "the files on GitHub are not the ones in $out"

  if [[ $(release_state) == draft ]]; then
    step "Publishing $tag"
    gh release edit "$tag" --repo "$repo" --draft=false --latest
  fi

  step "Checking the public downloads"
  mkdir -p "$work/public"
  for name in $assets; do
    curl -fsSL --retry 5 --retry-all-errors --max-time 600 -o "$work/public/$name" \
      "https://github.com/$repo/releases/download/$tag/$name" || fail "cannot download $name"
    cmp -s "$work/public/$name" "$out/$name" || fail "the published $name is not the file built here"
    print "OK: $name"
  done

  step "Updating Homebrew"
  update_homebrew
  print "\nReleased: https://github.com/$repo/releases/tag/$tag"
}

if [[ $mode == --publish ]]; then
  [[ $(release_state) != none ]] || fail "there is no release for $tag; run scripts/github-release.sh $tag --draft first"
  publish
  exit 0
fi

step "Checking everything is ready for $tag"
commit=$(git rev-parse -q --verify "refs/tags/$tag^{commit}") ||
  fail "there is no tag $tag; run: frk release $tag android --no-bump"
full=$(git show "$tag:pubspec.yaml" | sed -nE 's/^version: *([^ ]+).*/\1/p')
build=${full#*+}
[[ ${full%%+*} == "$version" ]] || fail "pubspec.yaml says $full at $tag"
[[ $(sed -nE 's/^version: *([^ ]+).*/\1/p' pubspec.yaml) == "$full" ]] ||
  fail "pubspec.yaml here is not $full; check out the commit you are releasing"

manifest=$dist/release-manifest.json
[[ -f $manifest ]] || fail "$manifest not found; run: frk release $tag android --no-bump"
[[ $(plutil -extract commit raw "$manifest") == "$commit" ]] || fail "$dist was not built from the commit tagged $tag"
(cd "$dist" && shasum -a 256 -c --quiet SHA256SUMS) || fail "the files in $dist have changed since they were built"
apk="$dist/my-little-crm-$full.apk"
[[ -f $apk ]] || fail "$apk not found"

awk -v heading="## [$version]" '
  index($0, "## [") == 1 { if (found) exit; found = (index($0, heading) == 1); next }
  found && /^\[[^]]+\]:/ { exit }
  found { print }
' CHANGELOG.md > "$work/notes.md"
grep -q '[^[:space:]]' "$work/notes.md" || fail "CHANGELOG.md has no section for $version"

if [[ $mode != --local ]]; then
  remote=$(git ls-remote origin "refs/tags/$tag^{}" | awk '{print $1}')
  [[ $remote == "$commit" ]] || fail "the tag $tag on GitHub is missing or different; run: git push origin main $tag"
  state=$(release_state)
  [[ $state != published ]] || fail "$tag is already published; use --publish to finish its Homebrew update"
  [[ $mode != --all ]] || clone_tap
fi

dmg="dist/macos/my-little-crm-$version-macos.dmg"
if [[ -d $app && -f $dmg ]] && check_app "$app" && check_dmg "$dmg"; then
  print "Using the notarized macOS app and DMG already in dist/macos."
elif [[ $mode == --local ]]; then
  fail "dist/macos has no notarized $full app and DMG; run scripts/build-macos.sh, then scripts/make-dmg.sh"
else
  # The Mac app must be the tagged code, like the APK.
  git diff --quiet "$tag" -- lib assets macos l10n.yaml pubspec.yaml pubspec.lock ||
    fail "the app's code here is not the code tagged $tag"
  if ! { [[ -d $app ]] && check_app "$app"; }; then
    step "Building the macOS app"
    scripts/build-macos.sh
  fi
  step "Making the DMG"
  scripts/make-dmg.sh
  check_app "$app" || fail "$app is not a notarized $full app"
  check_dmg "$dmg" || fail "$dmg is not a notarized $full DMG"
fi

if windows_ready 2>/dev/null; then
  print "Using the Windows files already in $windows."
elif [[ $mode == --local ]]; then
  print "No Windows files in $windows yet; a real run builds them on GitHub."
else
  step "Building for Windows on GitHub"
  build_windows
fi

step "Collecting the files"
rm -rf "$out"
mkdir -p "$out"
cp "$apk" "$out/my-little-crm-$version-android.apk"
cp "$dmg" "$out/"
# ditto keeps the bundle's symlinks, permissions and signature; Homebrew installs this one.
ditto -c -k --sequesterRsrc --keepParent "$app" "$out/my-little-crm-$version-macos.zip"
mkdir "$work/zip"
ditto -x -k "$out/my-little-crm-$version-macos.zip" "$work/zip"
check_app "$work/zip/My Little CRM.app" || fail "the macOS zip does not hold a notarized $full app"
if windows_ready 2>/dev/null; then cp "$windows/$setup" "$windows/$winzip" "$out/"; fi
(cd "$out" && for f in *; do shasum -a 256 "$f" > "$f.sha256"; done)

{
  print "\n### Downloads\n"
  print "| Platform | File |\n| --- | --- |"
  print "| macOS (Apple silicon) | \`my-little-crm-$version-macos.dmg\` |"
  print "| macOS with Homebrew | \`brew install --cask repasscloud/tap/my-little-crm\` |"
  print "| Android | \`my-little-crm-$version-android.apk\` |"
  if [[ -f $out/$setup ]]; then
    print "| Windows 10/11 (x64) installer | \`$setup\` |"
    print "| Windows 10/11 (x64), no installer | \`$winzip\` |"
  fi
  print "\nEach file has a matching \`.sha256\` checksum. The macOS app is signed and notarized by Apple."
  if [[ -f $out/$setup ]]; then
    print "\nThe Windows files are not code signed yet, so SmartScreen may warn about an unrecognised"
    print "app: choose **More info**, then **Run anyway**."
  fi
} >> "$work/notes.md"
cp "$work/notes.md" "$dist/notes.md"
ls -l "$out" | awk 'NR > 1 {print $5, $9}'

if [[ $mode == --local ]]; then
  print "\nRehearsal only: nothing was sent. The files are in $out and the notes in $dist/notes.md."
  exit 0
fi

step "Uploading to a draft release on GitHub"
details=(--repo "$repo" --title "My Little CRM $version" --notes-file "$work/notes.md")
if [[ $state == draft ]]; then
  gh release edit "$tag" "${details[@]}"
else
  gh release create "$tag" --draft --verify-tag "${details[@]}"
fi
gh release upload "$tag" "$out"/* --repo "$repo" --clobber

if [[ $mode == --draft ]]; then
  print "\nCheck the draft on GitHub, then publish it with: scripts/github-release.sh $tag --publish"
  exit 0
fi
publish
