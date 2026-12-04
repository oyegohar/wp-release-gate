---
name: wp-test-sites
description: Starts two throwaway WordPress test sites in Docker for release testing — one on the plugin's minimum WordPress and PHP versions, one on the newest — with the plugin build mounted and activated, and Plugin Check installed. Use when a release needs real-site tests, Plugin Check, screenshots or the accessibility scan.
---

# Test sites

Two sites on your computer, in Docker, made for testing and thrown away afterwards:

| Site | Address | WordPress | PHP |
|---|---|---|---|
| `wrg-min` | http://localhost:8081 | the plugin's `Requires at least` | the plugin's `Requires PHP` |
| `wrg-latest` | http://localhost:8082 | the newest release | 8.4 (`LATEST_PHP`) |

Both log in as **admin / admin**, have `WP_DEBUG` and `WP_DEBUG_LOG` on (errors go to `wp-content/debug.log`, not the
screen) and automatic updates off, so the minimum site stays on its version. The newest site has Plugin Check.

## Start
Build the plugin's release zip and unpack it first: test what ships, not your source folder.

```bash
PLUGIN_DIR=/path/to/unpacked/my-plugin bash <this skill>/scripts/setup-sites.sh
```

The versions come from the plugin's header (or readme.txt); override with `MIN_WP`, `MIN_PHP`, `LATEST_PHP`,
`MIN_PORT`, `LATEST_PORT`. The plugin folder is mounted **read-only**, so a test can't change your build. If the
plugin does not activate on a site, that is a release blocker: read that site's `wp-content/debug.log`.

To test a new build, unpack it to the same `PLUGIN_DIR` (or run the script again with the new path).

## Use
```bash
docker exec -u www-data wrg-min wp plugin list          # WP-CLI on a site
docker exec wrg-min tail -50 wp-content/debug.log        # PHP notices and errors
docker exec -u www-data wrg-latest wp plugin check my-plugin --include-experimental \
  --require=./wp-content/plugins/plugin-check/cli.php    # what run-checks.sh runs
```

Plugin Check runs its runtime checks only when the plugin is **active** and the command starts with
`wp plugin check <slug>` (the `--require` comes after). Without that, those checks are skipped and it still says
"No errors found". Prove they ran at least once with a plugin that has a known problem.

## Tests worth running on these sites
- Activate, use and deactivate the plugin on both sites; `debug.log` must stay free of the plugin's notices.
- **Update from the version users have:** install the live version from WordPress.org on a site, create real data
  with it (settings, content, scheduled events), then put the new build in place and check everything still works.
- Uninstall (`wp plugin uninstall <slug> --deactivate`) and check what is left in the database and in uploads.
- Every bug this release fixes: a test that fails on the old build and passes on the new one.

## Remove
```bash
docker compose -p wrg down -v      # the sites, their databases and files
```
