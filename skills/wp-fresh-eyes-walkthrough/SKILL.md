---
name: wp-fresh-eyes-walkthrough
description: Screenshots every admin screen of a WordPress plugin at desktop and phone width, scans each one for accessibility problems with axe-core (WCAG 2.2 AA), and reviews them as someone who has never seen the plugin. Use before every release, after the code is final but before the audits, so the fixes go into the same version.
---

# Fresh-eyes walkthrough

Code audits check rules and risks; tests check that things work. Neither asks whether a screen makes sense to
someone who has never seen it, or whether someone using a keyboard, a screen reader or voice control can use it.
This step does both, on **every** screen of the plugin, not only the ones that changed.

## Before you start
- A test site with the plugin active (the `wp-test-sites` skill gives you two at http://localhost:8081 and :8082,
  admin / admin).
- Node 18+, then once: `npm install` in this skill's `scripts/` folder (Playwright and axe-core, pinned).
  Playwright needs a browser once: `npx playwright install chromium`.
- `MENU` = how your admin pages' `page=` parameter starts (for `admin.php?page=my-plugin-settings`, use
  `MENU=my-plugin`). Screens outside your menu: `EXTRA="options-general.php?page=my-plugin"`.

## 1. Screenshots in two states
Run on a site with no data yet, then again after you have used the plugin (saved settings, created content):

```bash
cd <this skill>/scripts
BASE=http://localhost:8082 MENU=my-plugin STATE=empty node walkthrough.mjs ~/wrg-reports/walkthrough
BASE=http://localhost:8082 MENU=my-plugin STATE=data  node walkthrough.mjs ~/wrg-reports/walkthrough
```

Every screen and every tab is found from the admin menu, shot full-page at 1440 and 390 px, and any popup open on
arrival (welcome, "What's new", a tour) is shot before it is closed. Script errors, console errors and PHP notices
on the page are listed in `walkthrough.md`; each one is a finding.

## 2. Accessibility scan
Same site, same states:

```bash
BASE=http://localhost:8082 MENU=my-plugin STATE=empty node a11y-scan.mjs ~/wrg-reports/a11y
```

axe-core checks WCAG 2.0, 2.1 and 2.2 at levels A and AA on the plugin's part of each page (`#wpbody-content`,
without core's Screen Options, Help and update notices). It finds what a screenshot can't show: a control
nested inside another control, an accessible name that doesn't match the visible text (voice control users say
what they see), broken ARIA, measured contrast. Every **serious** or **critical** violation is a finding; the
script exits 1 when there is one. Read `a11y.md` for each element and the screens it is on.

## 3. Read every screenshot as a newcomer
Open every image (an AI that reads images can do this; so can a person). Check:
- **Words:** spelling, capital letters used the same way everywhere, no jargon, no internal codes or IDs in text a
  user reads (job #123, row IDs, option names), button labels that say what happens.
- **Dates and times:** the same format and time zone on every screen.
- **Defaults:** a setting that looks switched on but isn't saved; a field pre-filled with an example that looks
  like real data.
- **Empty states:** a new user's first look at each screen says what to do next.
- **Risky actions:** delete, reset or overwrite never shown as the main (primary) button, and always confirmed.
- **Phone width:** nothing cut off or overlapping; tables usable.
- **States the tests don't create:** a failed or stopped job, deleted data, a site in another time zone.

## 4. A second pair of eyes
Have the `wp-admin-ui-review` skill (or agent) review the same screenshots and `a11y.md` on its own, then merge
the two lists.

## 5. Report before fixing
Report the findings ranked (P1 breaks something or blocks a user, P2 confuses or excludes, P3 polish) with a
recommended fix for each. Fix what the owner approves, then run steps 1 and 2 again on the screens that changed.
