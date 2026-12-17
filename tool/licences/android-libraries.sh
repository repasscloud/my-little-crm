#!/usr/bin/env bash
# Writes the libraries in the Android release build to the given file, for
# tool/licences/check.dart --gradle. Builds nothing.
set -euo pipefail

out=${1:?usage: android-libraries.sh <output file>}
case $out in /*) ;; *) out=$PWD/$out ;; esac
cd "$(dirname "$0")/../../android"

# Flutter creates the Gradle wrapper, which isn't in the repository.
[[ -x gradlew ]] || (cd .. && flutter build apk --config-only)
: > "$out"
for configuration in releaseRuntimeClasspath coreLibraryDesugaring; do
  ./gradlew -q :app:dependencies --configuration "$configuration" >> "$out"
done
