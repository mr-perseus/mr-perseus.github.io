#!/usr/bin/env bash
# Fails when the pinned Ruby / github-pages versions drift from what GitHub Pages runs.
set -uo pipefail
fail=0

live=$(curl -fsS https://pages.github.com/versions.json) || { echo "FAIL: could not fetch pages.github.com/versions.json"; exit 1; }
read -r pages_ruby pages_github_pages < <(python3 -Ic \
  'import json,sys; d=json.load(sys.stdin); print(d["ruby"], d["github-pages"])' <<<"$live")

pinned_ruby=$(tr -d '[:space:]' < .ruby-version)
pinned_github_pages=$(sed -nE 's/^gem "github-pages", "= ([0-9.]+)".*/\1/p' Gemfile)

[[ "$pinned_ruby" == "${pages_ruby:-}" ]] || { echo "FAIL: .ruby-version is $pinned_ruby, Pages runs ${pages_ruby:-<unknown>}"; fail=1; }
[[ "$pinned_github_pages" == "${pages_github_pages:-}" ]] || { echo "FAIL: Gemfile pins github-pages ${pinned_github_pages:-<none>}, Pages runs ${pages_github_pages:-<unknown>}"; fail=1; }

[[ $fail -eq 0 ]] && echo "OK: pinned versions match GitHub Pages (ruby $pages_ruby, github-pages $pages_github_pages)"
exit $fail
