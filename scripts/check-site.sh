#!/usr/bin/env bash
# Checks the built site in _site/. Run after `bundle exec jekyll build`.
set -uo pipefail
fail=0

[[ -f _site/index.html ]] || { echo "FAIL: _site/index.html missing; run bundle exec jekyll build first"; exit 1; }

base="https://$(tr -d '[:space:]' < CNAME)"

while read -r page; do
  # Every page has a German version and an English one at the same path under en/.
  path=${page#_site/}
  if [[ $path == en/* ]]; then
    lang=en; de=${path#en/}; other=$de
  else
    lang=de-CH; de=$path; other=en/$path
  fi
  [[ -f _site/$other ]] || { echo "FAIL: $page has no other language version (_site/$other)"; fail=1; }
  de_url=/${de%index.html}
  en_url=/en$de_url
  [[ $lang == en ]] && other_url=$de_url || other_url=$en_url

  grep -q "<html lang=\"$lang\"" "$page" || { echo "FAIL: $page must declare lang=\"$lang\""; fail=1; }

  # The language switch links to the other version of this same page.
  grep -A5 'class="language-switch"' "$page" | grep -qF "<a href=\"$other_url\"" ||
    { echo "FAIL: $page has no language switch to $other_url"; fail=1; }

  # Search engines are told about both versions, with German as the default.
  for alt in "de-CH $de_url" "en $en_url" "x-default $de_url"; do
    grep -qF "hreflang=\"${alt% *}\" href=\"$base${alt#* }\"" "$page" ||
      { echo "FAIL: $page has no hreflang link for $alt"; fail=1; }
  done

  # The theme falls back to the German site description; English pages must not.
  if [[ $lang == en ]] && grep -q 'Persönliche Website' "$page"; then
    echo "FAIL: $page contains the German site description"; fail=1
  fi

  # One page heading: a "# Heading" in Markdown plus a front-matter title renders two.
  h1=$(grep -o '<h1[ >]' "$page" | wc -l | tr -d ' ')
  [[ $h1 -eq 1 ]] || { echo "FAIL: $page has $h1 <h1> elements, expected 1"; fail=1; }

  # No page menu while the site has a single page (see _includes/header.html).
  grep -q 'class="site-nav"' "$page" && { echo "FAIL: $page has a page menu (site-nav)"; fail=1; }
done < <(find _site -name '*.html' | sort)

# Only these files may be published. Anything else (CLAUDE.md, docs/, scripts/, a new
# AGENTS.md, ...) would go public: add it to exclude: in _config.yml, or list it here.
allowed='^((en/)?index\.html|feed\.xml|CNAME|assets/main\.css|assets/minima-social-icons\.svg)$'
unexpected=$(cd _site && find . -type f | sed 's#^\./##' | grep -vE "$allowed" | sort)
[[ -z $unexpected ]] || { echo "FAIL: unexpected files in _site/:"; sed 's/^/  /' <<<"$unexpected"; fail=1; }

[[ $fail -eq 0 ]] && echo "OK: site checks passed"
exit $fail
