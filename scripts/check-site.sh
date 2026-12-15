#!/usr/bin/env bash
# Checks the built site in _site/. Run after `bundle exec jekyll build`.
set -uo pipefail
fail=0
page=_site/index.html

[[ -f $page ]] || { echo "FAIL: $page missing; run bundle exec jekyll build first"; exit 1; }

# One page heading: a "# Heading" in Markdown plus a front-matter title renders two.
h1=$(grep -o '<h1[ >]' "$page" | wc -l | tr -d ' ')
[[ $h1 -eq 1 ]] || { echo "FAIL: $page has $h1 <h1> elements, expected 1"; fail=1; }

# The site is in Swiss Standard German (lang: de-CH in _config.yml).
grep -q '<html lang="de-CH"' "$page" || { echo "FAIL: $page must declare lang=\"de-CH\""; fail=1; }

# No page menu while the site has a single page (see _includes/header.html).
grep -q 'class="site-nav"' "$page" && { echo "FAIL: $page has a page menu (site-nav)"; fail=1; }

# Only these files may be published. Anything else (CLAUDE.md, docs/, scripts/, a new
# AGENTS.md, ...) would go public: add it to exclude: in _config.yml, or list it here.
allowed='^(index\.html|feed\.xml|CNAME|assets/main\.css|assets/minima-social-icons\.svg)$'
unexpected=$(cd _site && find . -type f | sed 's#^\./##' | grep -vE "$allowed" | sort)
[[ -z $unexpected ]] || { echo "FAIL: unexpected files in _site/:"; sed 's/^/  /' <<<"$unexpected"; fail=1; }

[[ $fail -eq 0 ]] && echo "OK: site checks passed"
exit $fail
