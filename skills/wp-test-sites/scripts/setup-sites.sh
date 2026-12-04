#!/usr/bin/env bash
# Starts two throwaway WordPress test sites in Docker and installs WordPress on them:
#   wrg-min     http://localhost:8081  the plugin's minimum WordPress and PHP
#   wrg-latest  http://localhost:8082  the newest WordPress, with Plugin Check
# Log in to both as admin / admin. The plugin is mounted read-only from PLUGIN_DIR and activated.
#
#   PLUGIN_DIR=/path/to/unpacked/my-plugin bash setup-sites.sh
#
# Optional: MIN_WP, MIN_PHP (default: the plugin's "Requires at least" / "Requires PHP"), LATEST_PHP (8.4),
#           MIN_PORT (8081), LATEST_PORT (8082), PLUGIN_SLUG (default: the folder name).
# Remove everything:  docker compose -p wrg down -v
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASSETS="$(cd "$HERE/../assets" && pwd)"
[ -d "${PLUGIN_DIR:-}" ] || { echo "Set PLUGIN_DIR to the unpacked plugin build (the folder inside your zip)." >&2; exit 64; }
PLUGIN_DIR="$(cd "$PLUGIN_DIR" && pwd)"
PLUGIN_SLUG="${PLUGIN_SLUG:-$(basename "$PLUGIN_DIR")}"

MAIN="$(grep -l -E '^[[:space:]/*#@]*Plugin Name:' "$PLUGIN_DIR"/*.php 2>/dev/null | head -1 || true)"
header() {
	local v=""
	[ -n "$MAIN" ] && v="$(grep -m1 -E "^[[:space:]/*#@]*$1:" "$MAIN" | sed -E "s/.*$1:[[:space:]]*//" | tr -d '\r' | grep -oE '^[0-9]+(\.[0-9]+)*' || true)"
	[ -z "$v" ] && [ -f "$PLUGIN_DIR/readme.txt" ] && v="$(grep -m1 -E "^$1:" "$PLUGIN_DIR/readme.txt" | sed -E "s/^$1:[[:space:]]*//" | grep -oE '^[0-9]+(\.[0-9]+)*' || true)"
	echo "$v"
}
MIN_WP="${MIN_WP:-$(header 'Requires at least')}"
MIN_WP="${MIN_WP:-6.2}"
MIN_PHP="${MIN_PHP:-$(header 'Requires PHP' | grep -oE '^[0-9]+\.[0-9]+' || true)}"
MIN_PHP="${MIN_PHP:-7.4}"
LATEST_PHP="${LATEST_PHP:-8.4}"
MIN_PORT="${MIN_PORT:-8081}"
LATEST_PORT="${LATEST_PORT:-8082}"
export PLUGIN_DIR PLUGIN_SLUG MIN_PHP LATEST_PHP MIN_PORT LATEST_PORT

echo "Plugin $PLUGIN_SLUG from $PLUGIN_DIR"
echo "Minimum site: WordPress $MIN_WP on PHP $MIN_PHP; newest site: latest WordPress on PHP $LATEST_PHP"
docker compose -p wrg -f "$ASSETS/compose.yml" --project-directory "$ASSETS" up -d

wp() {
	# wp <min|latest> <wp-cli arguments…>
	local site="$1"
	shift
	docker exec -u www-data -w /var/www/html -e WP_CLI_CACHE_DIR=/tmp/wp-cli-cache "wrg-$site" wp "$@"
}

for site in min latest; do
	port="$MIN_PORT"
	[ "$site" = latest ] && port="$LATEST_PORT"

	# The image copies WordPress in and writes wp-config.php on its first start.
	for _ in $(seq 1 60); do
		docker exec "wrg-$site" test -f /var/www/html/wp-config.php 2>/dev/null && break
		sleep 2
	done
	docker exec "wrg-$site" sh -c 'command -v wp >/dev/null || { curl -fsSL -o /usr/local/bin/wp https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && chmod +x /usr/local/bin/wp; }'

	if ! wp "$site" core is-installed >/dev/null 2>&1; then
		wp "$site" core install --url="http://localhost:$port" --title="wrg $site" --admin_user=admin \
			--admin_password=admin --admin_email=admin@example.test --skip-email
	fi

	if [ "$site" = min ]; then
		# compose.yml turns automatic updates off (WP-Cron would otherwise update the site); a lock left by an
		# earlier run would stop this update.
		wp min option delete core_updater.lock >/dev/null 2>&1 || true
		wp min core update --version="$MIN_WP" --force
		wp min core update-db >/dev/null
	else
		wp latest option delete core_updater.lock >/dev/null 2>&1 || true
		wp latest core update >/dev/null
		wp latest core update-db >/dev/null
		wp latest plugin install plugin-check --activate >/dev/null
	fi

	if wp "$site" plugin activate "$PLUGIN_SLUG"; then
		:
	else
		echo "!! $PLUGIN_SLUG did not activate on the $site site: that is a release blocker. See wp-content/debug.log." >&2
	fi
	echo "$site: WordPress $(wp "$site" core version), PHP $(docker exec "wrg-$site" php -r 'echo PHP_VERSION;'), http://localhost:$port/wp-admin (admin / admin)"
done
