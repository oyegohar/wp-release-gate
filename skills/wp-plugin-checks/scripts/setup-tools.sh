#!/usr/bin/env bash
# Installs the pinned check tools (PHPCS + WordPress Coding Standards + PHPCompatibility, PHPStan + WordPress stubs)
# into a folder outside your plugin, so nothing ends up in the plugin's zip.
#
#   bash setup-tools.sh            (installs into ~/.wp-release-gate/tools, or $WRG_TOOLS)
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLS="${WRG_TOOLS:-$HOME/.wp-release-gate/tools}"

need() {
	command -v "$1" >/dev/null 2>&1 || { echo "Missing: $1 — $2" >&2; exit 1; }
}
need php "PHP 7.4 or newer on the command line (macOS: brew install php)"
need composer "https://getcomposer.org/download/ (macOS: brew install composer)"

mkdir -p "$TOOLS/phpcs" "$TOOLS/phpstan"
cp "$HERE/../assets/composer-phpcs.json" "$TOOLS/phpcs/composer.json"
cp "$HERE/../assets/composer-phpstan.json" "$TOOLS/phpstan/composer.json"

echo "Installing PHPCS tools into $TOOLS/phpcs …"
( cd "$TOOLS/phpcs" && composer update --no-interaction --no-progress --quiet )
echo "Installing PHPStan tools into $TOOLS/phpstan …"
( cd "$TOOLS/phpstan" && composer update --no-interaction --no-progress --quiet )

echo
"$TOOLS/phpcs/vendor/bin/phpcs" -i
"$TOOLS/phpstan/vendor/bin/phpstan" --version
echo
echo "Done. Also used by run-checks.sh when present:"
echo "  - Docker: PHP lint on your minimum and the newest PHP, and Plugin Check in a test site (wp-test-sites skill)."
echo "  - ClamAV (clamscan) and PHP Malware Finder: the scanners web hosts run on your plugin's files."
