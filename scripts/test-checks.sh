#!/usr/bin/env bash
# Tests check-site.sh: builds variants of the site in a temporary directory and checks
# that each one passes, or fails for the expected reason. Needs the gems installed;
# scripts/verify.sh does that and runs this.
set -uo pipefail
cd "$(dirname "$0")/.."
export BUNDLE_GEMFILE=$PWD/Gemfile
[[ -z ${BUNDLE_PATH:-} ]] || BUNDLE_PATH=$(realpath "$BUNDLE_PATH")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

new_page() { printf -- '---\nlayout: page\ntitle: Test\n---\nTest\n' > "$1"; }
# Adds a page menu with the given links.
menu() {
  local links='' url
  for url in "$@"; do links+="<a href=\"$url\">Test</a>"; done
  sed -i "s#{% include language-switch.html %}#<nav class=\"site-nav\">$links</nav>\n&#" _includes/header.html
}

# Each variant changes a copy of the site.
unchanged() { :; }
new_page_pair() { new_page test.md; new_page en/test.md; }
menu_per_language() {
  new_page_pair
  menu '{% if page.lang == "en" %}/en/test/{% else %}/test/{% endif %}'
}
only_german() { new_page test.md; }
only_english() { new_page en/test.md; }
no_front_matter() { echo Test > test.md; echo Test > en/test.md; }
repo_tooling() { sed -i '/- CLAUDE.md/d' _config.yml; }
no_language_switch() { sed -i '/include language-switch/d' _includes/header.html; }
no_hreflang() { sed -i '/x-default/d' _includes/head.html; }
wrong_language() { sed -i 's/lang: en/lang: fr/' _config.yml; }
german_description() { sed -i 's/Personal website/Persönliche Website/' _config.yml; }
two_headings() { echo '# Test' >> index.md; }
menu_on_one_page_site() { menu /; }
menu_mixes_languages() { new_page_pair; menu /test/ /en/test/; }

# run <variant> <expected FAIL text, or empty when it must pass>
run() {
  local dir=$tmp/$1 log=$tmp/$1.log status
  mkdir "$dir"
  git ls-files -z --cached --others --exclude-standard | xargs -0 cp --parents -t "$dir"
  (
    cd "$dir" || exit 1
    "$1"
    bundle exec jekyll build > "$log.build" 2>&1 || { echo "build failed:"; tail -n 5 "$log.build"; exit 2; }
    scripts/check-site.sh
  ) > "$log" 2>&1
  status=$?
  if [[ -z $2 && $status -eq 0 ]] || { [[ -n $2 && $status -eq 1 ]] && grep -qF "$2" "$log"; }; then
    echo "ok: $1"
  else
    echo "FAIL: $1 (expected: ${2:-pass}; exit $status)"; sed 's/^/  /' "$log"; return 1
  fi
}

pids=()
start() { run "$@" & pids+=($!); (( ${#pids[@]} % 4 )) || wait "${pids[@]: -4}"; }
start unchanged ''
start new_page_pair ''
start menu_per_language ''
start only_german '/test/ has no other language version'
start only_english '/en/test/ has no other language version'
start no_front_matter 'unexpected files'
start repo_tooling 'unexpected files'
start no_language_switch 'has no language switch'
start no_hreflang 'has no hreflang link for x-default'
start wrong_language 'must declare lang="en"'
start german_description 'contains the German site description'
start two_headings 'has 2 <h1> elements'
start menu_on_one_page_site 'has a page menu'
start menu_mixes_languages 'page menu links to the other language'

fail=0
for pid in "${pids[@]}"; do wait "$pid" || fail=1; done
[[ $fail -eq 0 ]] && echo "OK: check-site.sh tests passed"
exit $fail
