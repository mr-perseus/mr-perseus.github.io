#!/usr/bin/env bash
# Checks what GitHub Pages actually serves. Usage: scripts/check-live.sh [attempts] [delay-seconds]
# Retries because the Pages CDN can serve the previous version for up to ~10 minutes.
set -uo pipefail
base="https://$(tr -d '[:space:]' < CNAME)"
attempts=${1:-1}
delay=${2:-60}

check_once() {
  local fail=0 page h1 code p
  page=$(curl -fsSL "$base/?nocache=$(date +%s)") || { echo "FAIL: could not fetch $base/"; return 1; }

  # Same page checks as check-site.sh, on the live page.
  h1=$(grep -o '<h1[ >]' <<<"$page" | wc -l | tr -d ' ')
  [[ $h1 -eq 1 ]] || { echo "FAIL: live page has $h1 <h1> elements, expected 1"; fail=1; }
  grep -q '<html lang="de-CH"' <<<"$page" || { echo "FAIL: live page must declare lang=\"de-CH\""; fail=1; }
  grep -q 'class="site-nav"' <<<"$page" && { echo "FAIL: live page has a page menu (site-nav)"; fail=1; }

  # Repo tooling excluded in _config.yml must not be served.
  for p in CLAUDE.html docs/agents/domain.html scripts/check.sh; do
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
