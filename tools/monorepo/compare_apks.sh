#!/usr/bin/env bash
# compare_apks.sh FOLDER: ids, labels and permissions of the release APKs against the ones built before the migration.
A=$(ls "$LOCALAPPDATA"/Android/Sdk/build-tools/*/aapt.exe D:/*/Sdk/build-tools/*/aapt.exe 2>/dev/null | tail -n 1)
[ -n "$A" ] || { echo "aapt not found"; exit 1; }
fail=0
for f in assistant customer; do
  "$A" dump badging "$1/app-$f-release.apk" | grep -E "^package|permission|application-label:|sdkVersion|targetSdk|launchable" |
    diff --strip-trailing-cr "$(dirname "$0")/baseline/$f.txt" - && echo "$f: same id, label and permissions" || fail=1
  echo "$f: $(stat -c %s "$1/app-$f-release.apk") bytes, scanner files: $(unzip -l "$1/app-$f-release.apk" | grep -c barhopper)"
done
exit $fail
