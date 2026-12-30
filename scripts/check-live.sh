#!/usr/bin/env bash
# Checks what GitHub Pages actually serves. Usage: scripts/check-live.sh [attempts] [delay-seconds]
# Retries because the Pages CDN can serve the previous version for up to ~10 minutes.
set -uo pipefail
source scripts/page-checks.sh
base=$site_url
attempts=${1:-1}
delay=${2:-60}

check_once() {
  local fail=0 page code p path
  while read -r path; do
    page=$(curl -fsSL "$base$path?nocache=$(date +%s)") || { echo "FAIL: could not fetch $base$path"; fail=1; continue; }
    check_page "$path" "$page" || fail=1
  done < <(list_language_versions)

  # Repo tooling excluded in _config.yml must not be served.
  for p in CLAUDE/ GLOSSARY/ docs/agents/domain/ scripts/check.sh; do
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
