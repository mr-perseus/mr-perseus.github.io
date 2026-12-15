#!/usr/bin/env bash
# Checks the built site in _site/. Run after `bundle exec jekyll build`.
set -uo pipefail
fail=0
page=_site/index.html

[[ -f $page ]] || { echo "FAIL: $page missing; run bundle exec jekyll build first"; exit 1; }

# One page heading: a "# Heading" in Markdown plus a front-matter title renders two.
h1=$(grep -o '<h1[ >]' "$page" | wc -l | tr -d ' ')
[[ $h1 -eq 1 ]] || { echo "FAIL: $page has $h1 <h1> elements, expected 1"; fail=1; }

grep -q '<html lang="de-CH"' "$page" || { echo "FAIL: $page must declare lang=\"de-CH\""; fail=1; }

[[ $fail -eq 0 ]] && echo "OK: site checks passed"
exit $fail
