#!/usr/bin/env bash
# Checks the built site in _site/. Run after `bundle exec jekyll build`.
set -uo pipefail
source scripts/page-checks.sh
fail=0

[[ -f _site/index.html ]] || { echo "FAIL: _site/index.html missing; run bundle exec jekyll build first"; exit 1; }

versions=$(list_language_versions)
while read -r path; do
  # Every page exists in both languages, at the same path under /en/.
  other=$(other_version "$path")
  grep -qxF "$other" <<<"$versions" || { echo "FAIL: $path has no other language version ($other)"; fail=1; }
  file=_site${path}index.html
  [[ -f $file ]] || { echo "FAIL: $path was not built ($file missing)"; fail=1; continue; }
  check_page "$path" "$(<"$file")" || fail=1
done <<<"$versions"

# Only the language versions and these files may be published. Anything else (CLAUDE.md, docs/,
# scripts/, a new AGENTS.md, ...) would go public: add it to exclude: in _config.yml,
# or list it here.
allowed=$(sed 's#^/##; s#$#index.html#' <<<"$versions"
  printf '%s\n' feed.xml CNAME assets/main.css assets/minima-social-icons.svg)
unexpected=$(cd _site && find . -type f | sed 's#^\./##' | grep -vxF "$allowed" | sort)
[[ -z $unexpected ]] || { echo "FAIL: unexpected files in _site/:"; sed 's/^/  /' <<<"$unexpected"
  echo "  If this is a new page, its Markdown file must start with front matter (---), like index.md."
  echo "  If it is repo tooling, add it to exclude: in _config.yml."; fail=1; }

[[ $fail -eq 0 ]] && echo "OK: site checks passed"
exit $fail
