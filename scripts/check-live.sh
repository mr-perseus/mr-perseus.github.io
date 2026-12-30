#!/usr/bin/env bash
# Checks what GitHub Pages actually serves. Usage: scripts/check-live.sh [attempts] [delay-seconds]
# Retries because the Pages CDN can serve the previous version for up to ~10 minutes.
set -uo pipefail
base="https://$(tr -d '[:space:]' < CNAME)"
attempts=${1:-1}
delay=${2:-60}

check_once() {
  local fail=0 page h1 code p path lang other
  # Same page checks as check-site.sh, on the live home page in both languages.
  while read -r path lang other; do
    page=$(curl -fsSL "$base$path?nocache=$(date +%s)") || { echo "FAIL: could not fetch $base$path"; fail=1; continue; }
    h1=$(grep -o '<h1[ >]' <<<"$page" | wc -l | tr -d ' ')
    [[ $h1 -eq 1 ]] || { echo "FAIL: live $path has $h1 <h1> elements, expected 1"; fail=1; }
    grep -q "<html lang=\"$lang\"" <<<"$page" || { echo "FAIL: live $path must declare lang=\"$lang\""; fail=1; }
    grep -A5 'class="language-switch"' <<<"$page" | grep -qF "<a href=\"$other\"" ||
      { echo "FAIL: live $path has no language switch to $other"; fail=1; }
    grep -q 'class="site-nav"' <<<"$page" && { echo "FAIL: live $path has a page menu (site-nav)"; fail=1; }
  done <<<$'/ de-CH /en/\n/en/ en /'

  # Repo tooling excluded in _config.yml must not be served.
  for p in CLAUDE.html GLOSSARY.html docs/agents/domain.html scripts/check.sh; do
    code=$(curl -s -o /dev/null -w '%{http_code}' "$base/$p?nocache=$(date +%s)")
    [[ $code == 404 ]] || { echo "FAIL: $base/$p returned $code, expected 404"; fail=1; }
  done
  return $fail
}

for ((i = 1; i <= attempts; i++)); do
  if check_once; then echo "OK: live site checks passed ($base)"; exit 0; fi
  ((i < attempts)) && { echo "... attempt $i/$attempts failed, retrying in ${delay}s"; sleep "$delay"; }
done
exit 1
