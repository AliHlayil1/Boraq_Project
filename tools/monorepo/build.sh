#!/usr/bin/env bash
# build.sh ADMIN SUPER_ADMIN ASSISTANT CUSTOMER: the folder to build each app from. Run from the repository root.
# Both web builds run together, then the APKs one at a time: Gradle needs the memory.
O="$PWD/build/monorepo"; mkdir -p "$O"; R="$PWD"; fail=0
web(){ (cd "$R/$2" && flutter build web --no-pub -t lib/$3.dart -o "$O/web_$1" > "$O/web_$1.log" 2>&1; r=$?; echo "web $1 exit=$r"; exit $r); }
apk(){ (cd "$R/$2" && flutter build apk --no-pub --flavor $1 -t lib/main_$1.dart > "$O/apk_$1.log" 2>&1; r=$?; echo "apk $1 exit=$r"; [ $r = 0 ] && cp build/app/outputs/flutter-apk/app-$1-release.apk "$O/"; exit $r); }
web admin "$1" main & a=$!; sleep 3; web super_admin "$2" main_super_admin & b=$!
wait $a || fail=1; wait $b || fail=1
apk assistant "$3" || fail=1; apk customer "$4" || fail=1
[ $fail = 0 ] && bash "$R/tools/monorepo/compare_apks.sh" "$O"; exit $((fail | $?))
