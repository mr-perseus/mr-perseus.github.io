#!/usr/bin/env bash
# Repo guardrail: run locally or in CI. Exits non-zero on any failure.
set -uo pipefail
fail=0

# CNAME keeps the custom domain pointed at this site.
if [[ "$(tr -d '[:space:]' < CNAME 2>/dev/null)" != "www.janfrei.ch" ]]; then
  echo "FAIL: CNAME must contain exactly www.janfrei.ch"; fail=1
fi

# _config.yml's url must point at the same domain as CNAME.
url=$(sed -nE 's/^url:[[:space:]]*"?([^"[:space:]]*)"?[[:space:]]*$/\1/p' _config.yml 2>/dev/null)
if [[ "$url" != "https://$(tr -d '[:space:]' < CNAME 2>/dev/null)" ]]; then
  echo "FAIL: _config.yml url must be https://<domain in CNAME>"; fail=1
fi

# The site's core files must exist (the ignore checks below pass for missing paths).
for p in CNAME _config.yml index.md Gemfile .ruby-version; do
  [[ -f $p ]] || { echo "FAIL: missing file: $p"; fail=1; }
done

# .gitignore must ignore these...
for p in _site/x .jekyll-cache/x .jekyll-metadata .sass-cache/x .bundle/x vendor/bundle/x \
         .env .env.local .claude/settings.local.json CLAUDE.local.md .scratch/x \
         .DS_Store Thumbs.db desktop.ini .idea/x .vscode/settings.json x.swp; do
  git check-ignore -q --no-index "$p" || { echo "FAIL: should be ignored: $p"; fail=1; }
done

# ...and must never ignore these.
for p in CNAME index.md _config.yml .ruby-version CLAUDE.md .gitignore docs/agents/domain.md Gemfile Gemfile.lock \
         .env.example .vscode/extensions.json .claude/settings.json; do
  git check-ignore -q --no-index "$p" && { echo "FAIL: should be tracked: $p"; fail=1; }
done

[[ $fail -eq 0 ]] && echo "OK: all checks passed"
exit $fail
