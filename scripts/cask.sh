#!/usr/bin/env zsh
# Prints the Homebrew cask for a release. scripts/github-release.sh pushes it to
# homebrew-tap, so change the cask here, not there.
#
#   scripts/cask.sh <version> <macOS zip sha256>
set -euo pipefail

[[ $# -eq 2 && $1 =~ '^[0-9]+\.[0-9]+\.[0-9]+$' && $2 =~ '^[0-9a-f]{64}$' ]] || { sed -n '2,5p' "$0" >&2; exit 64; }

sed -e "s/@VERSION@/$1/" -e "s/@SHA@/$2/" <<'CASK'
cask "my-little-crm" do
  version "@VERSION@"
  sha256 "@SHA@"

  url "https://github.com/repasscloud/my-little-crm/releases/download/v#{version}/my-little-crm-#{version}-macos.zip"
  name "My Little CRM"
  desc "Private, offline record of who you spoke with and what was said"
  homepage "https://github.com/repasscloud/my-little-crm"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates false
  depends_on arch: :arm64
  depends_on macos: :monterey

  app "My Little CRM.app"

  # The records themselves are in the container: only --zap moves them to the Trash.
  zap trash: [
    "~/Library/Application Scripts/com.repasscloud.mylittlecrm",
    "~/Library/Containers/com.repasscloud.mylittlecrm",
    "~/Library/Preferences/com.repasscloud.mylittlecrm.plist",
  ]
end
CASK
