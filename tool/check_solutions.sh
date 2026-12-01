#!/usr/bin/env bash
# Runs a lesson's tests against the reference solutions instead of your code, in a copy of the
# exercises: the tests must pass there. Your files are not touched.
#
#   tool/check_solutions.sh 05        # lesson 05
#   tool/check_solutions.sh           # every lesson
set -euo pipefail
cd "$(dirname "$0")/.."

lesson=${1:-}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

for package in exercises flutter_exercises; do
  [[ -d solutions/$package ]] || continue
  cp -r "$package" "$work/$package"
  rm -rf "$work/$package/.dart_tool" "$work/$package/build"
  cp -r "solutions/$package/." "$work/$package/"
  tests=()
  if [[ -n $lesson ]]; then
    for t in "$work/$package"/test/lesson_"$lesson"*_test.dart; do [[ -e $t ]] && tests+=("$t"); done
    [[ ${#tests[@]} -gt 0 ]] || continue
  fi
  echo "== $package ${lesson:+lesson $lesson}"
  if [[ $package == exercises ]]; then
    (cd "$work/$package" && dart pub get >/dev/null && dart test "${tests[@]}")
  else
    (cd "$work/$package" && flutter pub get >/dev/null && flutter test "${tests[@]}")
  fi
done
