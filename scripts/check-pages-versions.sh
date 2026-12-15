#!/usr/bin/env bash
# Fails when the pinned Ruby / github-pages versions drift from what GitHub Pages runs.
set -uo pipefail
fail=0

live=$(curl -fsS https://pages.github.com/versions.json) || { echo "FAIL: could not fetch pages.github.com/versions.json"; exit 1; }
want_ruby=$(python3 -Ic 'import json,sys; print(json.load(sys.stdin)["ruby"])' <<<"$live")
want_gp=$(python3 -Ic 'import json,sys; print(json.load(sys.stdin)["github-pages"])' <<<"$live")

have_ruby=$(tr -d '[:space:]' < .ruby-version)
have_gp=$(sed -nE 's/^gem "github-pages", "= ([0-9.]+)".*/\1/p' Gemfile)

[[ "$have_ruby" == "$want_ruby" ]] || { echo "FAIL: .ruby-version is $have_ruby, Pages runs $want_ruby"; fail=1; }
[[ "$have_gp" == "$want_gp" ]] || { echo "FAIL: Gemfile pins github-pages ${have_gp:-<none>}, Pages runs $want_gp"; fail=1; }

[[ $fail -eq 0 ]] && echo "OK: pinned versions match GitHub Pages (ruby $want_ruby, github-pages $want_gp)"
exit $fail
