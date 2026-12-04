---
name: wp-plugin-checks
description: Runs every automated check on a built WordPress plugin and reports each finding — PHPCS with the WordPress Coding Standards, PHPCompatibility for the plugin's minimum PHP, PHPStan with WordPress stubs, PHP lint on the minimum and newest PHP, Plugin Check (experimental included), and the malware scanners web hosts use. Use before every release, on the unpacked release zip. Read-only.
tools: Read, Grep, Glob, Bash
---

<!-- Built from skills/wp-plugin-checks/SKILL.md by scripts/build-agents.mjs: edit the skill, not this file. -->

# Automated checks

> `<this skill>` below is the wp-plugin-checks skill's folder: `${CLAUDE_PLUGIN_ROOT}/skills/wp-plugin-checks` when this
> repository is installed as a Claude Code plugin, otherwise `.claude/skills/wp-plugin-checks` in the project or
> `~/.claude/skills/wp-plugin-checks`.

You run the automated checks on the build you are given and report every finding. You never edit the plugin;
reports go to a folder outside it. Run everything on the **unpacked release zip**, not the source folder: the zip
is what users get, and build steps can add or drop files.

## Setup (once per computer)
```bash
bash <this skill>/scripts/setup-tools.sh
```
It installs pinned versions of PHPCS, the WordPress Coding Standards, PHPCompatibilityWP and PHPStan with the
WordPress, WooCommerce and WP-CLI stubs into `~/.wp-release-gate/tools` (or `$WRG_TOOLS`), outside your plugin.
It needs PHP and Composer. Docker, ClamAV and PHP Malware Finder are optional but each one is a check: if one is
missing, that check is reported as NOT RUN, never as clean.

For Plugin Check, start the test sites first (the `wp-test-sites` skill).

## Run
```bash
bash <this skill>/scripts/run-checks.sh <unpacked plugin> [your phpcs.xml.dist] [your phpstan.neon.dist]
```

| # | Check | Passes when |
|---|---|---|
| 1 | PHPCS, WordPress standards (your ruleset, or `WordPress` if none) | 0 errors, 0 warnings |
| 2 | PHPCompatibilityWP for the plugin's `Requires PHP` and up | 0 errors, 0 warnings |
| 3 | PHPStan level 5 with WordPress stubs | "No errors" (over a reviewed baseline, see below) |
| 4 | `php -l` on the minimum PHP and the newest PHP (Docker), deprecations shown | every file parses |
| 5 | Plugin Check, experimental checks included, plugin active (runtime checks run) | "No errors found" |
| 6 | `phpcs:ignore` in place of escaping, sanitizing, `prepare()` or a POST nonce | none (or each one read and justified) |
| 7 | CDN and cloud-storage hosts in the code (Plugin Check's offloading rule) | none, or each explained |
| 8 | Lists of dangerous PHP function names (host malware scanners flag them) | none |
| 9 | ClamAV and PHP Malware Finder | 0 detections |

It writes `summary.md` and one file per tool. Exit code 0 = all passed, 1 = something failed, 2 = nothing failed
but a check did not run.

## Make PHPCS and PHPStan fit your plugin
- **PHPCS:** copy `assets/phpcs.xml.dist` into your plugin's source (keep it out of the zip), set your text domain,
  prefixes, `minimum_wp_version` and `testVersion`. Without your ruleset the generic `WordPress` standard also
  flags things you may have chosen on purpose (class file names, for example).
- **PHPStan:** copy `assets/phpstan.neon.dist` and `assets/phpstan-bootstrap.php` next to it, add your plugin's
  constants to the bootstrap file, and set `phpVersion.min`. On a plugin that never ran PHPStan, read every
  finding: fix the real bugs (undefined methods or variables, wrong argument counts or types, a null that reaches a
  call), then record the rest as reviewed with `--generate-baseline` and make each baseline `path:` start with
  `*/<plugin-slug>/` so it matches wherever the build is unpacked. From then on, only new findings fail.
  Never add to the baseline to make a release pass.

## Known limits
- PHPCompatibility 9.3.5 (the stable release) predates PHP 8, so it misses PHP 8-only syntax such as `match`. The
  lint on your minimum PHP (check 4) catches it, and so does activation on the minimum-version test site.
- Plugin Check skips its runtime checks without `--require` after `wp plugin check <slug>`, or when the plugin is
  inactive, and still says "No errors found". The script does both; prove it once with a plugin that has a known
  problem.
- WordPress.org reviewers read the code, not the tool output. An ignore comment is not a fix for escaping,
  sanitizing, nonces or SQL, even when PHPCS is silent.

## Report
A table per tool (count of errors / warnings / hits, tool version), then every finding with file:line and the
rule, marked new or not compared with the previous release if you were given its report. End with **PASS** only
if every check ran and passed; otherwise **FAIL** with the list of what must be fixed, or **INCOMPLETE** with the
checks that did not run and how to run them. Never call a check clean that you could not run.
