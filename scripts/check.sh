#!/usr/bin/env bash
# Repo guardrail: run locally or in CI. Exits non-zero on any failure.
set -uo pipefail
fail=0

# CNAME keeps the custom domain pointed at this site.
if [[ "$(tr -d '[:space:]' < CNAME 2>/dev/null)" != "www.janfrei.ch" ]]; then
  echo "FAIL: CNAME must contain exactly www.janfrei.ch"; fail=1
fi

# .gitignore must ignore these...
for p in _site/x .jekyll-cache/x .jekyll-metadata .sass-cache/x .bundle/x vendor/bundle/x \
         .env .env.local .claude/settings.local.json CLAUDE.local.md .scratch/x \
         .DS_Store Thumbs.db desktop.ini .idea/x .vscode/settings.json x.swp; do
  git check-ignore -q --no-index "$p" || { echo "FAIL: should be ignored: $p"; fail=1; }
done

# ...and must never ignore these.
for p in CNAME index.html CLAUDE.md .gitignore docs/agents/domain.md Gemfile Gemfile.lock \
         .env.example .vscode/extensions.json .claude/settings.json; do
  git check-ignore -q --no-index "$p" && { echo "FAIL: should be tracked: $p"; fail=1; }
done

[[ $fail -eq 0 ]] && echo "OK: all checks passed"
exit $fail
