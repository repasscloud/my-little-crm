#!/usr/bin/env zsh
# Replaced by `frk run` (flutter-release-kit); this wrapper keeps the old usage.
#   scripts/run.sh                      list everything you can run on
#   scripts/run.sh "<name or id>"       run there (boots simulators/emulators if needed)
#   scripts/run.sh "<target>" --release extra args go to frk run (--release, --profile)
set -euo pipefail
frk=$(command -v frk || print -r -- "$HOME/.pub-cache/bin/frk")
[[ -x $frk ]] || { print -u2 "frk is not installed: dart pub global activate flutter_release_kit (see https://github.com/repasscloud/flutter-release-kit/blob/main/doc/RELEASING.md part 2)"; exit 1; }
cd "${0:A:h}/.."
exec "$frk" run "$@"
