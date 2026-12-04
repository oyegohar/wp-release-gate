# Release evidence: <plugin> X.Y.Z

The file the release critic reads. Fill every section; write "not run" and why rather than leaving one out.

## The build
- Zip: `<file>`, SHA-256 `<checksum>`; unpacked at `<path>`
- Branch and commit: `<branch>` @ `<sha>`; diff since the live version: `git diff vA.B.C..HEAD` (<n> files)
- Live version on WordPress.org: A.B.C

## What changed
One line per change, with the user-visible effect.

## Walkthrough
- Screens: <n> at 1440 and 390 px, states: empty, data. Script, console or PHP errors: <none / list>
- Accessibility scan: <n> serious or critical (was <n>); report `<path>/a11y.md`
- Findings and what happened to each (fixed in <commit> / accepted by <who>, because …)

## Audits
| Audit | Run on | Result | Open findings |
|---|---|---|---|
| wp-org-review | build + diff | | |
| wp-security-audit | changed code: <areas> | | |
| wp-plugin-checks | build | PASS / FAIL / INCOMPLETE | |

Every finding: fixed (commit) or accepted risk (reason, who accepted it).

## Real-site tests
| Test | Site (WordPress / PHP) | Result | Evidence |
|---|---|---|---|
| Activate, use, deactivate | min, latest | | debug.log |
| Update from A.B.C with real data | | | |
| Each fixed bug: fails on old, passes on new | | | |
| Uninstall | | | |
| Multisite / integrations | | | |

## Not run, and why

## Accepted risks

## Rollback
How users get back to a working site if this release is bad, and whether it was checked.
