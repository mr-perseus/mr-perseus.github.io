#!/usr/bin/env bash
# Builds the site and runs all checks, apart from the Pages version check. CI's build job
# runs this too. The first run installs the gems into vendor/bundle (ignored by git).
set -euo pipefail
cd "$(dirname "$0")/.."
export BUNDLE_PATH=${BUNDLE_PATH:-vendor/bundle}
scripts/check.sh
bundle check >/dev/null 2>&1 || bundle install
bundle exec jekyll build
scripts/check-site.sh
scripts/test-checks.sh
