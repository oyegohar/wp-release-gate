#!/usr/bin/env bash
# Runs every automated check on an UNPACKED plugin build (the folder inside your release zip) and writes a report.
#
#   bash run-checks.sh <plugin folder> [phpcs ruleset] [phpstan config]
#
# Environment (all optional):
#   WRG_TOOLS       tools folder from setup-tools.sh            (default ~/.wp-release-gate/tools)
#   WRG_OUT         report folder                               (default ./wrg-checks-<date-time>)
#   WRG_PHP_NEWEST  newest PHP to lint with                     (default 8.4)
#   WRG_SITE        test-site container for Plugin Check        (default wrg-latest, from the wp-test-sites skill)
#   WRG_PMF         path to php-malware-finder's `phpmalwarefinder` script
#
# Exit code: 0 all passed, 1 something failed, 2 nothing failed but a check could not run (the run is incomplete).
set -uo pipefail

PLUGIN_ARG="${1:-}"
if [ -z "$PLUGIN_ARG" ] || [ ! -d "$PLUGIN_ARG" ]; then
	echo "Usage: run-checks.sh <unpacked plugin folder> [phpcs ruleset] [phpstan config]" >&2
	exit 64
fi
PLUGIN="$(cd "$PLUGIN_ARG" && pwd)"
RULESET="${2:-}"
PHPSTAN_CONFIG="${3:-}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLS="${WRG_TOOLS:-$HOME/.wp-release-gate/tools}"
OUT="${WRG_OUT:-$PWD/wrg-checks-$(date +%Y%m%d-%H%M%S)}"
SLUG="$(basename "$PLUGIN")"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

ROWS=""
FAILS=0
NOTRUN=0
row() {
	# row <check> <PASS|FAIL|WARN|NOT RUN> <detail>
	ROWS="${ROWS}| $1 | $2 | $3 |"$'\n'
	printf '%-32s %-8s %s\n' "$1" "$2" "$3"
	case "$2" in
		FAIL) FAILS=$((FAILS + 1)) ;;
		"NOT RUN") NOTRUN=$((NOTRUN + 1)) ;;
	esac
}

# --- What the plugin says it needs ---------------------------------------------------------------------------------
MAIN="$(grep -l -E '^[[:space:]/*#@]*Plugin Name:' "$PLUGIN"/*.php 2>/dev/null | head -1)"
header() {
	local v=""
	[ -n "$MAIN" ] && v="$(grep -m1 -E "^[[:space:]/*#@]*$1:" "$MAIN" | sed -E "s/.*$1:[[:space:]]*//" | tr -d '\r' | sed -E 's/[[:space:]]+$//')"
	[ -z "$v" ] && [ -f "$PLUGIN/readme.txt" ] && v="$(grep -m1 -E "^$1:" "$PLUGIN/readme.txt" | sed -E "s/^$1:[[:space:]]*//" | tr -d '\r' | sed -E 's/[[:space:]]+$//')"
	echo "$v"
}
REQ_PHP="$(header 'Requires PHP')"
REQ_PHP="${REQ_PHP:-7.4}"
REQ_PHP="$(echo "$REQ_PHP" | grep -oE '^[0-9]+\.[0-9]+')"
REQ_WP="$(header 'Requires at least')"
NEWEST="${WRG_PHP_NEWEST:-8.4}"

if [ -n "$MAIN" ]; then echo "Plugin:  $SLUG ($(basename "$MAIN"))"; else echo "Plugin:  $SLUG (no file with a Plugin Name header found)"; fi
echo "Needs:   PHP ${REQ_PHP}+, WordPress ${REQ_WP:-?}+"
echo "Report:  $OUT"
echo

PHPCS="$TOOLS/phpcs/vendor/bin/phpcs"
PHPSTAN="$TOOLS/phpstan/vendor/bin/phpstan"
totals() { php -r '$j = json_decode( (string) file_get_contents( $argv[1] ), true ); echo (int) ( $j["totals"]["errors"] ?? -1 ), " ", (int) ( $j["totals"]["warnings"] ?? -1 );' "$1" 2>/dev/null || echo "-1 -1"; }

# --- 1. PHPCS: WordPress Coding Standards ---------------------------------------------------------------------------
if [ -x "$PHPCS" ]; then
	if [ -n "$RULESET" ]; then
		"$PHPCS" --standard="$RULESET" -q --report-json="$OUT/phpcs.json" --report-full="$OUT/phpcs.txt" "$PLUGIN" >/dev/null 2>&1
	else
		"$PHPCS" --standard=WordPress --extensions=php --ignore='*/vendor/*,*/node_modules/*' \
			--runtime-set minimum_wp_version "${REQ_WP:-6.2}" -q \
			--report-json="$OUT/phpcs.json" --report-full="$OUT/phpcs.txt" "$PLUGIN" >/dev/null 2>&1
	fi
	read -r E W <<< "$(totals "$OUT/phpcs.json")"
	if [ "$E" -lt 0 ]; then
		row "PHPCS (WordPress)" "NOT RUN" "PHPCS did not produce a report: see $OUT/phpcs.txt"
	elif [ "$E" -eq 0 ] && [ "$W" -eq 0 ]; then
		row "PHPCS (WordPress)" "PASS" "0 errors, 0 warnings${RULESET:+ (ruleset $(basename "$RULESET"))}"
	else
		row "PHPCS (WordPress)" "FAIL" "$E errors, $W warnings: phpcs.txt"
	fi

	# --- 2. PHPCompatibility for the plugin's minimum PHP ---------------------------------------------------------
	"$PHPCS" --standard=PHPCompatibilityWP --runtime-set testVersion "${REQ_PHP}-" --extensions=php \
		--ignore='*/node_modules/*' -q --report-json="$OUT/phpcompat.json" --report-full="$OUT/phpcompat.txt" "$PLUGIN" >/dev/null 2>&1
	read -r E W <<< "$(totals "$OUT/phpcompat.json")"
	if [ "$E" -lt 0 ]; then
		row "PHPCompatibility ${REQ_PHP}+" "NOT RUN" "no report: see $OUT/phpcompat.txt"
	elif [ "$E" -eq 0 ] && [ "$W" -eq 0 ]; then
		row "PHPCompatibility ${REQ_PHP}+" "PASS" "0 errors, 0 warnings"
	else
		row "PHPCompatibility ${REQ_PHP}+" "FAIL" "$E errors, $W warnings: phpcompat.txt"
	fi
else
	row "PHPCS (WordPress)" "NOT RUN" "run setup-tools.sh first"
	row "PHPCompatibility ${REQ_PHP}+" "NOT RUN" "run setup-tools.sh first"
fi

# --- 3. PHPStan with WordPress stubs ---------------------------------------------------------------------------------
if [ -x "$PHPSTAN" ]; then
	CFG="$PHPSTAN_CONFIG"
	NOTE=""
	if [ -z "$CFG" ]; then
		mkdir -p "$OUT/phpstan"
		MIN_ID="$(echo "$REQ_PHP" | awk -F. '{ printf "%d%02d00", $1, $2 }')"
		sed -E "s/min: [0-9]+ .*/min: $MIN_ID/" "$HERE/../assets/phpstan.neon.dist" > "$OUT/phpstan/phpstan.neon"
		cp "$HERE/../assets/phpstan-bootstrap.php" "$OUT/phpstan/phpstan-bootstrap.php"
		CFG="$OUT/phpstan/phpstan.neon"
		NOTE=" (default config: add your plugin's constants to a copy of phpstan-bootstrap.php for exact results)"
	fi
	( cd "$TOOLS/phpstan" && vendor/bin/phpstan analyse -c "$CFG" --memory-limit=2G --no-progress --error-format=raw "$PLUGIN" ) > "$OUT/phpstan.txt" 2>&1
	CODE=$?
	N="$(grep -cE '^/.+:[0-9]+:' "$OUT/phpstan.txt")"
	if [ "$CODE" -eq 0 ]; then
		row "PHPStan level 5" "PASS" "no errors${NOTE}"
	elif [ "$CODE" -eq 1 ] && [ "$N" -gt 0 ]; then
		row "PHPStan level 5" "FAIL" "$N findings: phpstan.txt${NOTE}"
	else
		row "PHPStan level 5" "NOT RUN" "PHPStan stopped (exit $CODE): see phpstan.txt"
	fi
else
	row "PHPStan level 5" "NOT RUN" "run setup-tools.sh first"
fi

# --- 4. PHP lint on the minimum and the newest PHP (Docker) ---------------------------------------------------------
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
	for V in "$REQ_PHP" "$NEWEST"; do
		# The same images the test sites use (wp-test-sites), so lint needs no extra download.
		docker run --rm --entrypoint sh -v "$PLUGIN":/p:ro "wordpress:php${V}-apache" -c \
			'find /p -name "*.php" -print0 | xargs -0 -n1 php -d error_reporting=E_ALL -d display_errors=1 -l 2>&1 | grep -v "^No syntax errors"; exit 0' \
			> "$OUT/lint-php$V.txt" 2>&1
		if grep -qiE "Unable to find image|manifest unknown|docker:" "$OUT/lint-php$V.txt"; then
			row "PHP $V lint" "NOT RUN" "could not start wordpress:php${V}-apache: lint-php$V.txt"
		elif [ -s "$OUT/lint-php$V.txt" ]; then
			row "PHP $V lint" "FAIL" "$(grep -cE 'error|Deprecated|Warning' "$OUT/lint-php$V.txt") problems: lint-php$V.txt"
		else
			row "PHP $V lint" "PASS" "every file parses, no deprecations"
		fi
	done
else
	row "PHP lint" "NOT RUN" "Docker is not running"
fi

# --- 5. Plugin Check in the test site ---------------------------------------------------------------------------------
SITE="${WRG_SITE:-wrg-latest}"
if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' 2>/dev/null | grep -qx "$SITE"; then
	WP="docker exec -u www-data -w /var/www/html $SITE wp"
	if ! docker exec "$SITE" test -d "/var/www/html/wp-content/plugins/$SLUG"; then
		row "Plugin Check" "NOT RUN" "$SLUG is not in $SITE's plugins folder (set PLUGIN_DIR for the test sites)"
	else
		$WP plugin activate "$SLUG" >/dev/null 2>&1
		# The runtime checks only run when the plugin is active and `plugin check <slug>` comes first, with --require.
		$WP plugin check "$SLUG" --include-experimental --format=csv \
			--require=./wp-content/plugins/plugin-check/cli.php > "$OUT/plugin-check.csv" 2>&1
		PE="$(grep -c ',ERROR,' "$OUT/plugin-check.csv")"
		PW="$(grep -c ',WARNING,' "$OUT/plugin-check.csv")"
		if grep -q "No errors found" "$OUT/plugin-check.csv"; then
			row "Plugin Check" "PASS" "No errors found (experimental checks included)"
		elif [ "$PE" -gt 0 ] || [ "$PW" -gt 0 ]; then
			[ "$PE" -gt 0 ] && STATUS="FAIL" || STATUS="WARN"
			row "Plugin Check" "$STATUS" "$PE errors, $PW warnings: plugin-check.csv"
		else
			row "Plugin Check" "NOT RUN" "unexpected output: plugin-check.csv"
		fi
	fi
else
	row "Plugin Check" "NOT RUN" "test site $SITE is not running (wp-test-sites skill)"
fi

# --- 6. What reviewers and host scanners look for in the text ----------------------------------------------------------
IGN="$(grep -rnE 'phpcs:(ignore|disable)[^\n]*(EscapeOutput|PreparedSQL\.|ValidatedSanitizedInput|NonceVerification\.Missing)' \
	--include='*.php' "$PLUGIN" 2>/dev/null | grep -v '/vendor/' | sed "s#$PLUGIN/##")"
if [ -n "$IGN" ]; then
	echo "$IGN" > "$OUT/phpcs-ignores.txt"
	row "phpcs:ignore on security rules" "WARN" "$(echo "$IGN" | wc -l | tr -d ' ') lines to read: an ignore in place of escaping, sanitizing, prepare() or a POST nonce is not accepted (phpcs-ignores.txt)"
else
	row "phpcs:ignore on security rules" "PASS" "none for escaping, SQL, POST nonces or input"
fi

HOSTS="$(grep -rnoiE '(amazonaws\.com|cloudfront\.net|cloudflare\.com|cdnjs\.cloudflare|jsdelivr\.net|unpkg\.com|githubusercontent\.com|bootstrapcdn\.com|fonts\.googleapis\.com)' \
	"$PLUGIN" 2>/dev/null | sed "s#$PLUGIN/##")"
if [ -n "$HOSTS" ]; then
	echo "$HOSTS" > "$OUT/remote-hosts.txt"
	row "Offloaded-content hosts" "WARN" "$(echo "$HOSTS" | wc -l | tr -d ' ') mentions: Plugin Check may reject them even in strings (remote-hosts.txt)"
else
	row "Offloaded-content hosts" "PASS" "no CDN or cloud-storage hosts in the code"
fi

DANGER="$(grep -rnE "['\"](exec|system|passthru|shell_exec|proc_open|popen|eval|assert)['\"][^;]{0,80}['\"](exec|system|passthru|shell_exec|proc_open|popen|eval|assert)['\"][^;]{0,80}['\"](exec|system|passthru|shell_exec|proc_open|popen|eval|assert)['\"]" \
	--include='*.php' "$PLUGIN" 2>/dev/null | sed "s#$PLUGIN/##")"
if [ -n "$DANGER" ]; then
	echo "$DANGER" > "$OUT/dangerous-lists.txt"
	row "Dangerous-function lists" "WARN" "host malware scanners flag lists like these (dangerous-lists.txt)"
else
	row "Dangerous-function lists" "PASS" "none found"
fi

# --- 7. Malware scanners hosts run ------------------------------------------------------------------------------------------
if command -v clamscan >/dev/null 2>&1; then
	clamscan -r -i "$PLUGIN" > "$OUT/clamav.txt" 2>&1
	HITS="$(grep -cE ' FOUND$' "$OUT/clamav.txt")"
	[ "$HITS" -eq 0 ] && row "ClamAV" "PASS" "0 detections" || row "ClamAV" "FAIL" "$HITS detections: clamav.txt"
else
	row "ClamAV" "NOT RUN" "clamscan not installed (macOS: brew install clamav; then freshclam)"
fi
if [ -n "${WRG_PMF:-}" ] && [ -x "$WRG_PMF" ]; then
	"$WRG_PMF" "$PLUGIN" > "$OUT/pmf.txt" 2>&1
	HITS="$(grep -cE '^[A-Za-z_]+ ' "$OUT/pmf.txt")"
	[ "$HITS" -eq 0 ] && row "PHP Malware Finder" "PASS" "0 hits" || row "PHP Malware Finder" "WARN" "$HITS hits to read: pmf.txt"
else
	row "PHP Malware Finder" "NOT RUN" "set WRG_PMF to its phpmalwarefinder script (github.com/jvoisin/php-malware-finder)"
fi

# --- Summary ----------------------------------------------------------------------------------------------------------------
{
	echo "# Automated checks: $SLUG"
	echo
	echo "$(date '+%Y-%m-%d %H:%M'), $PLUGIN, needs PHP ${REQ_PHP}+ and WordPress ${REQ_WP:-?}+."
	echo
	echo "| Check | Result | Detail |"
	echo "|---|---|---|"
	printf '%s' "$ROWS"
	echo
	if [ "$FAILS" -gt 0 ]; then
		echo "**FAIL:** $FAILS check(s) failed."
	elif [ "$NOTRUN" -gt 0 ]; then
		echo "**INCOMPLETE:** nothing failed, but $NOTRUN check(s) did not run. A check that did not run is not clean."
	else
		echo "**PASS:** every check ran and passed (read every WARN before you release)."
	fi
} > "$OUT/summary.md"

echo
tail -1 "$OUT/summary.md"
echo "Summary: $OUT/summary.md"
[ "$FAILS" -gt 0 ] && exit 1
[ "$NOTRUN" -gt 0 ] && exit 2
exit 0
