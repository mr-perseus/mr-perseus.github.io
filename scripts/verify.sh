#!/usr/bin/env bash
# Builds the site and runs the checks CI runs on a pull request, apart from the Pages
# version check. The first run installs the gems into vendor/bundle (ignored by git).
set -euo pipefail
cd "$(dirname "$0")/.."
export BUNDLE_PATH=${BUNDLE_PATH:-vendor/bundle}
scripts/check.sh
bundle check >/dev/null 2>&1 || bundle install
bundle exec jekyll build
scripts/check-site.sh
