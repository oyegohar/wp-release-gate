---
name: wp-release-gate
description: The full release procedure for a WordPress plugin — build, fresh-eyes walkthrough, independent audits, automated checks, real-site tests, a go/no-go verdict, then GitHub and the WordPress.org SVN. Nothing is published until every step passes. Use whenever a plugin version is to be released or checked for release ("release 1.4.0", "is this ready?", "ship it to WordPress.org").
---

# The release gate

A plugin runs on sites its developer will never see. A bad release can take those sites down, and a guideline
problem can get the plugin closed on WordPress.org. So nothing is published (GitHub release, WordPress.org SVN, a
zip for clients) until the version passes this gate:

- the **fresh-eyes walkthrough** found nothing open, and the accessibility scan has no serious or critical issue;
- every **audit** ran on the final code and has nothing open: `wp-org-review`, `wp-security-audit`,
  `wp-plugin-checks` (PASS);
- the **real-site tests** pass on the exact build that ships, on the minimum and the newest versions, including the
  update from the version users have now;
- the **release critic** says GO (or GO WITH CONDITIONS, with every condition met and checked again).

Every finding is fixed, or written down as an accepted risk with the reason and who accepted it. A code change
after a verdict means that check looks again at the change. If anything still feels uncertain after all of that,
check again: no deadline is worth a broken site.

Follow the steps in order. Don't skip one because an earlier version passed it. Say plainly in the report if a
step could not run.

In Claude Code with this repository's agents installed, run the audits in step 3 as the agents of the same names,
in parallel and in the background. In other tools, use the skills of the same names one after another.

## 1. Prepare the candidate
- Work on a release branch; merge in anything from the main branch first.
- A new version for every change: the plugin header `Version`, any version constant, `Stable tag` in
  readme.txt, a changelog entry, and an upgrade notice (under 300 characters) for this version.
- Build the release zip the way you always ship it, unpack it into a scratch folder, and run **every** check on
  that unpacked build. Keep the zip: the one you publish must be byte-identical to the one you tested
  (`diff -rq` or a checksum).

## 2. Fresh-eyes walkthrough (before the audits, so its fixes go into this version)
Use the `wp-fresh-eyes-walkthrough` skill on the test sites (`wp-test-sites`): screenshots of every screen at
desktop and phone width, empty and with data, the accessibility scan, a newcomer's read of every screenshot and a
second review by `wp-admin-ui-review`. Report the findings with a recommendation, fix what is approved, and
repeat on the screens that changed.

## 3. Audits (read-only, independent of each other)
- `wp-org-review` on the whole build, looking hardest at the diff since the live version.
- `wp-security-audit` on new and changed code; name the riskiest areas in the request (anything that reads
  uploads or remote data, writes files, runs SQL built from data, or works for logged-out visitors).
- `wp-plugin-checks` on the unpacked build (it runs the tools; it must report PASS).

Give each one the paths: the unpacked build, the source repository, and `git diff <live-tag>..HEAD`. For a
first submission there is no live version: each audit covers the whole plugin.

## 4. Real-site tests (`wp-test-sites`)
At least:
- activate, use every changed feature and deactivate on the minimum-version and newest sites; `debug.log` free of
  the plugin's notices;
- the **update from the live version with real data**: install the live version, create settings and content with
  it, update to the new build, check every feature and that nothing was lost (for a first submission, a fresh
  install with real-looking data instead; say so in the evidence);
- for every bug fixed, a test that fails on the old build and passes on the new one;
- uninstall: what the plugin promises to remove is removed, and nothing else;
- multisite, and any plugin you integrate with (WooCommerce, a page builder…), if you support them;
- new WordPress.org screenshots if a screen in the readme's list changed.

## 5. Go / no-go
Write the evidence file (`assets/release-evidence.md` in this skill is the template): what was checked, on which
build, the results and logs, every finding and what happened to it, and what was not run and why. Give it and the
diff to `wp-release-critic`. Fix its blocking conditions, re-test them, and run the critic again after a second
round of fixes. Release only on GO, or GO WITH CONDITIONS once every condition is met. Tell the owner the verdict
and the accepted risks.

## 6. Release
Only when the owner says so:
- Commit, merge the release branch, tag `vX.Y.Z`, push; a GitHub release with the tested zip if you publish one.
- A first submission: upload the tested zip at https://wordpress.org/plugins/developers/add/. Answer the review
  team's emails with fixes that go through this gate again. Once the plugin is approved you get its SVN
  repository; commit the approved version with the steps below.
- WordPress.org SVN (a working copy of `https://plugins.svn.wordpress.org/<slug>`):
  ```bash
  svn update
  rsync -a --delete --exclude .svn /path/to/unpacked-build/ trunk/
  svn add --force trunk                                         # new files
  svn status trunk | sed -n 's/^! *//p' | while IFS= read -r f; do svn rm "$f"; done   # removed files
  diff -rq --exclude .svn trunk /path/to/unpacked-build        # must print nothing
  svn ci trunk assets -m "Version X.Y.Z"
  svn cp trunk tags/X.Y.Z && svn ci tags -m "Tag X.Y.Z"
  ```
  New or changed screenshots and banners go in `assets/` with `svn:mime-type image/png` (or `image/jpeg`).
- Verify: the WordPress.org page and the plugin API (`https://api.wordpress.org/plugins/info/1.2/?action=plugin_information&request[slug]=<slug>`)
  show the new version, the download zip equals your build, the screenshots load.

## If a release goes wrong
Roll forward with X.Y.Z+1. Pointing `Stable tag` back only changes new installs: WordPress never offers sites a
lower version. Installing the previous zip over the new one by hand is a last resort; check first that the old
version can still read data the new one wrote.
