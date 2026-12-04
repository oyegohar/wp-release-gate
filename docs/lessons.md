# Lessons learned

Each rule in the skills comes from something that went wrong, or nearly did, while shipping a plugin on
WordPress.org. Here is the list, with what to do about each one.

## WordPress.org review
- **An ignore comment is not a fix.** The Plugin Review Team reads the code, not the PHPCS result. A
  `// phpcs:ignore` next to unescaped output, unsanitized input, a missing nonce or an unprepared query gets the
  same request as if the comment were not there. Fix the code; keep ignores for real false positives, with a
  reason.
- **`%i` needs WordPress 6.2.** The identifier placeholder in `$wpdb->prepare()` arrived in 6.2. Using it means
  `Requires at least: 6.2`, and testing on 6.2.
- **Some hosts are rejected even in a string.** Plugin Check's offloaded-content rule flags CDN and cloud-storage
  hosts (for example amazonaws.com or jsdelivr) anywhere in the code, including a string that never loads
  anything. Know every remote host in your plugin and why it is there.
- **Keep "WordPress" out of the name, and in practice "WP" too.** The trademark guideline covers the plugin name
  and slug, and reviewers ask for a leading "WP" to go as well.
- **Locked features are trialware.** A feature in the free plugin that shows but refuses to work until someone pays
  breaks guideline 5. Show paid features as clearly separate, or not at all.

## Tools that say "clean" when they did not check
- **Plugin Check can skip its runtime checks and still say "No errors found".** They run only when the plugin is
  active and the command starts with `wp plugin check <slug>`, with `--require=./wp-content/plugins/plugin-check/cli.php`
  after it. Prove once that they ran, with a plugin that has a known problem.
- **PHPCompatibility 9.3.5 predates PHP 8.** It misses PHP 8-only syntax such as `match`. Lint on your minimum PHP
  and activate on a minimum-version site: both catch it.
- **A check that did not run is not a pass.** Every script here reports NOT RUN and ends INCOMPLETE rather than
  green when a tool is missing.
- **`npm install <pkg> --no-save` removes packages your package.json doesn't list**, Playwright included. Pin
  every package in package.json.

## Hosts and servers
- **Host malware scanners judge text, not intent.** A list of dangerous PHP function names (written to *block*
  them), a long base64 string or a bundled library that uses `eval` can get a site suspended by its host. Scan
  your build with ClamAV and PHP Malware Finder before release, and keep such lists out of the code.
- **Don't rely on PHP extensions you didn't check for.** Local stacks such as XAMPP and Laragon often ship without
  extensions you take for granted (zip, for example). Check with `extension_loaded()` and have a fallback, or say
  so clearly.
- **Your minimum versions are a promise.** Test on exactly `Requires at least` and `Requires PHP`; most surprises
  live there.

## Test sites
- **A test site must stay on its version.** WP-Cron (and WP-CLI, which can run it) will update an old test site
  in the background unless automatic updates are off. The test sites here turn them off.
- **Sites that are too alike hide bugs.** Local development tools often give every site the same database user,
  password and table prefix. Anything that moves data between sites (migration, import, sync, restore) can pass
  there and fail on real hosts. Test between sites that differ.
- **Loopback requests need the same port inside and outside.** WordPress calls itself (WP-Cron, Site Health,
  background jobs) at the address it knows; in Docker that only works when the web server listens on the same port
  the site's URL uses. The test sites here are set up that way.
- **Long tests and sleeping laptops don't mix.** Run long tests under `caffeinate -i` on a Mac, and keep the lid
  open: a test that "failed" overnight may have been a sleeping computer.

## Users
- **Test the update, not only the install.** Most real users update from the version they have, with their data.
  Install the live version, use it, then update: that is where data gets lost.
- **Screenshots don't show accessibility.** A screen can look perfect while a control nested in another control
  traps a screen reader user, or a button's spoken name doesn't match its visible text so voice control can't find
  it. Run the axe-core scan on every screen.
- **WordPress never offers a lower version.** Pointing `Stable tag` back only changes new installs. When a release
  goes wrong, the way out is a fast X.Y.Z+1, so keep the release process quick enough to do that safely.
