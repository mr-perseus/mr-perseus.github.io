# Shared by check-site.sh (built files) and check-live.sh (served pages). Source it
# from the repo root.
site_url="https://$(tr -d '[:space:]' < CNAME)"

# Prints the address of every language version: a Markdown file with front matter at
# the root (German) or in en/ (English). Files without front matter (CLAUDE.md, ...) are repo tooling, not pages.
list_language_versions() {
  local f p
  for f in *.md en/*.md; do
    [[ -f $f && $(head -n 1 "$f" | tr -d '\r') == --- ]] || continue
    p=/${f%.md}
    if [[ $p == */index ]]; then echo "${p%index}"; else echo "$p/"; fi
  done
}

# Prints the address of the same page's other language version.
other_version() {
  if [[ $1 == /en/* ]]; then echo "${1#/en}"; else echo "/en$1"; fi
}

# check_page <address> <html>: checks one language version. Prints a FAIL line per problem, returns 1 if any.
check_page() {
  local path=$1 html=$2 fail=0 lang=de-CH de_path=$1 other alt h1 menu url
  other=$(other_version "$path")
  [[ $path == /en/* ]] && { lang=en; de_path=$other; }

  grep -q "<html lang=\"$lang\"" <<<"$html" || { echo "FAIL: $path must declare lang=\"$lang\""; fail=1; }

  # The language switch links to the other version of this same page.
  [[ $(grep -A5 'class="language-switch"' <<<"$html") == *"<a href=\"$other\""* ]] ||
    { echo "FAIL: $path has no language switch to $other"; fail=1; }

  # Search engines are told about both versions, with German as the default.
  for alt in "de-CH $de_path" "en /en$de_path" "x-default $de_path"; do
    grep -qF "hreflang=\"${alt% *}\" href=\"$site_url${alt#* }\"" <<<"$html" ||
      { echo "FAIL: $path has no hreflang link for $alt"; fail=1; }
  done

  # The theme falls back to the German site description; English pages must not.
  if [[ $lang == en ]] && grep -q 'Persönliche Website' <<<"$html"; then
    echo "FAIL: $path contains the German site description"; fail=1
  fi

  # One page heading: a "# Heading" in Markdown plus a front-matter title renders two.
  h1=$(grep -o '<h1[ >]' <<<"$html" | wc -l | tr -d ' ')
  [[ $h1 -eq 1 ]] || { echo "FAIL: $path has $h1 <h1> elements, expected 1"; fail=1; }

  # No page menu while the home page is the only page (see _includes/header.html).
  if [[ $(list_language_versions | grep -vcE '^/(en/)?$') -eq 0 ]] && grep -q 'class="site-nav"' <<<"$html"; then
    echo "FAIL: $path has a page menu (site-nav)"; fail=1
  fi

  # A page menu lists only this language; the language switch leads to the other one.
  if [[ $html == *'class="site-nav"'* ]]; then
    menu=${html#*'class="site-nav"'}
    menu=${menu%%</nav>*}
    while read -r url; do
      [[ $url == /en/* ]] && alt=en || alt=de-CH
      [[ $alt == "$lang" || $menu != *"href=\"$url\""* ]] ||
        { echo "FAIL: $path: page menu links to the other language ($url)"; fail=1; }
    done < <(list_language_versions)
  fi
  return $fail
}
