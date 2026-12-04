<p align="center">
  <img src="assets/banner.png" width="100%" alt="wp-release-gate. Nothing ships until it passes the gate. Agents and skills for WordPress plugins: WordPress.org review, security audit, automated checks, walkthrough and accessibility, real-site tests and a go/no-go critic.">
</p>

<p align="center">
  <a href="https://github.com/oyegohar/wp-release-gate/releases"><img src="https://img.shields.io/github/v/release/oyegohar/wp-release-gate?style=flat-square&color=FF6A3D&label=release" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-1E3A7B?style=flat-square" alt="License: MIT"></a>
  <a href="https://agentskills.io"><img src="https://img.shields.io/badge/format-Agent%20Skills-1E3A7B?style=flat-square" alt="Agent Skills format"></a>
  <a href="#-install"><img src="https://img.shields.io/badge/works%20with-7%20AI%20tools-1E3A7B?style=flat-square" alt="Works with 7 AI tools"></a>
</p>

**AI agents and skills that check a WordPress plugin before it ships.** Point your AI tool at your plugin and it
runs a full release check, the way a careful senior developer would:

- ✅ a **WordPress.org review** against the guidelines the Plugin Review Team uses
- ✅ a **security audit** from an attacker's point of view
- ✅ every **automated check**: PHPCS, PHPCompatibility, PHPStan, Plugin Check and two malware scanners
- ✅ a **fresh-eyes walkthrough** of every admin screen, with an accessibility scan
- ✅ **tests on real WordPress sites** at your minimum and the newest versions
- ✅ a **critic** that tries to prove the release is *not* ready, and ends with GO or NO-GO

It is the release flow behind [Wrensafe](https://wordpress.org/plugins/wrensafe/), a free backup, restore and
migration plugin on WordPress.org: every Wrensafe version goes through it. The rules come from real releases,
real review-team feedback and real bugs caught before users saw them.

Works with **Claude Code, Cursor, GitHub Copilot, OpenAI Codex, Google Antigravity, Gemini CLI and Windsurf**. The
skills follow the open [Agent Skills](https://agentskills.io) format, and Claude Code also gets them as agents that
run side by side.

## 👋 Who it's for

- 🆕 **Your first plugin:** find what the WordPress.org review team would send back, and fix it before you submit.
- 🔁 **Every update:** make sure the update works for the people who already use your plugin, with their data.
- 🏢 **Agencies and freelancers:** put every client plugin through the same gate, with a written record of what was
  checked.

## 🚀 Your first plugin on WordPress.org?

Every new plugin on WordPress.org is reviewed by hand before it is approved, and since October 2024 every new
submission must pass [Plugin Check](https://wordpress.org/plugins/plugin-check/) first. Each problem the review
team finds costs a round of emails, fixes and another review. Most of those problems are the same ones every time,
and wp-release-gate looks for all of them:

- ❌ output that is not escaped
- ❌ input that is not sanitized
- ❌ a form or AJAX handler without a nonce and a capability check
- ❌ SQL without `$wpdb->prepare()`
- ❌ a "phone home" without the user's consent
- ❌ a feature locked until someone pays (trialware)
- ❌ "WordPress" or "WP" at the start of the plugin name
- ❌ a readme that doesn't match the code

**Before you submit:**

1. Build the zip you are going to submit, and unpack it.
2. Ask your AI tool: *"This plugin is not on WordPress.org yet. Run the release gate on
   /path/to/unpacked/my-plugin before I submit it."*
3. Fix what it finds, and run it again until the critic says GO.
4. Submit that same zip at [wordpress.org/plugins/developers/add](https://wordpress.org/plugins/developers/add/).

💡 No Docker yet? Start with `wp-org-review` and `wp-security-audit`: they only need your AI tool. Once the plugin
is live, run the full gate on every update.

## 🔍 How it works

```mermaid
flowchart LR
    A[Build the<br/>release zip] --> B[Fresh-eyes walkthrough<br/>every screen + accessibility]
    B --> C1[WordPress.org<br/>review]
    B --> C2[Security<br/>audit]
    B --> C3[Automated<br/>checks]
    C1 --> D[Real-site tests<br/>minimum + newest versions<br/>update from the live version]
    C2 --> D
    C3 --> D
    D --> E{Release<br/>critic}
    E -- NO-GO --> F[Fix and<br/>test again] --> E
    E -- GO --> G[Publish<br/>GitHub + WordPress.org]
```

1. 📦 **Build** the zip you will ship, and run every check on that exact build.
2. 👀 **Walk through** every admin screen at desktop and phone width, empty and with data, with an
   [axe-core](https://github.com/dequelabs/axe-core) accessibility scan (WCAG 2.2 AA) and a newcomer's read.
3. 🔎 **Audit** with three independent reviewers: the WordPress.org guidelines, an attacker's view of the code,
   and the automated tools.
4. 🐳 **Test on real sites** in Docker: your `Requires at least` / `Requires PHP` and the newest WordPress, plus the
   update from the version your users have now.
5. ⚖️ **Go / no-go:** a critic reads all the evidence and looks for the path nobody tested.
6. 🚢 **Publish** only on GO, and only when you say so.

The reviewers only read and report: they never change your code. You decide what gets fixed.

## 🧩 What's inside

| | Name | Type | What it does |
|---|---|---|---|
| 🚦 | `wp-release-gate` | Skill | The whole procedure above, step by step, including the WordPress.org SVN release |
| 📜 | `wp-org-review` | Skill + agent | Reads the plugin like the Plugin Review Team: the 18 guidelines, escaping, nonces, SQL, trialware, readme |
| 🔐 | `wp-security-audit` | Skill + agent | Traces every entry point an attacker can reach: access control, injection, paths, leaks in error messages |
| 🧪 | `wp-plugin-checks` | Skill + agent | Runs PHPCS, PHPCompatibility, PHPStan, PHP lint, Plugin Check, ClamAV and PHP Malware Finder |
| ⚖️ | `wp-release-critic` | Skill + agent | Tries to show the release is not ready; ends with GO, GO WITH CONDITIONS or NO-GO |
| 🎨 | `wp-admin-ui-review` | Skill + agent | Reviews admin screens for clarity, WordPress.org UI rules and WCAG 2.2 AA |
| 👀 | `wp-fresh-eyes-walkthrough` | Skill | Screenshots and an accessibility scan of every admin screen, found from your menu |
| 🐳 | `wp-test-sites` | Skill | Two throwaway WordPress sites in Docker: your minimum versions and the newest |

The scripts that do the work live inside the skills: `run-checks.sh` and `setup-tools.sh` (automated checks),
`setup-sites.sh` with a Docker Compose file (test sites), and `walkthrough.mjs` and `a11y-scan.mjs` (Playwright and
axe-core). Each one runs on its own, without an AI tool, too.

## 📦 Install

### Claude Code: as a plugin (recommended)
In Claude Code:
```
/plugin marketplace add oyegohar/wp-release-gate
/plugin install wp-release-gate@wp-release-gate
```
You get every skill and agent; plugin skills are named `wp-release-gate:<skill>`.

### Any tool: with the install script
```bash
git clone https://github.com/oyegohar/wp-release-gate
bash wp-release-gate/install.sh <tool> /path/to/your-plugin-project    # one project
bash wp-release-gate/install.sh <tool> --global                        # every project
```

| Tool | `<tool>` | Project folder | Global folder | Use a skill |
|---|---|---|---|---|
| Claude Code | `claude` | `.claude/skills/` and `.claude/agents/` | `~/.claude/skills/` and `~/.claude/agents/` | automatic, or `/wp-release-gate` |
| Cursor | `cursor` | `.cursor/skills/` | `~/.cursor/skills/` | automatic, or by name |
| GitHub Copilot (VS Code) | `copilot` | `.github/skills/` | `~/.copilot/skills/` | automatic, or `/wp-release-gate` |
| OpenAI Codex | `codex` | `.agents/skills/` | `~/.agents/skills/` | automatic, or `$wp-release-gate` |
| Google Antigravity | `antigravity` | `.agents/skills/` | `~/.gemini/config/skills/` | automatic, or `/wp-release-gate` |
| Gemini CLI | `gemini` | `.agents/skills/` | `~/.agents/skills/` | automatic |
| Windsurf (Devin) | `windsurf` | `.agents/skills/` | `~/.agents/skills/` | automatic, or `/wp-release-gate` |

Folders checked against each tool's documentation in December 2026. `.agents/skills/` is the shared folder most
tools now read; Cursor also reads `.claude/skills/`. If your tool reads another folder, copy the folders in
`skills/` there: each one is self-contained.

### By hand
Copy the folders in `skills/` into your tool's skills folder, and for Claude Code the files in `agents/` into
`.claude/agents/`.

## ⚡ Quick start

**What you need**

| For | You need |
|---|---|
| The reviews (`wp-org-review`, `wp-security-audit`, `wp-release-critic`) | Only your AI tool |
| The automated checks | PHP and Composer (Docker for Plugin Check and the PHP lint) |
| The test sites | Docker |
| The walkthrough and accessibility scan | Node.js 18+ and a test site (the Docker ones, or your own local site) |
| The admin UI review | The walkthrough's screenshots |

```bash
# 1. Once per computer: the check tools (pinned versions, outside your plugin).
bash .claude/skills/wp-plugin-checks/scripts/setup-tools.sh

# 2. Build your release zip, unpack it, and start the test sites with it.
PLUGIN_DIR=/path/to/unpacked/my-plugin bash .claude/skills/wp-test-sites/scripts/setup-sites.sh

# 3. Ask your AI tool:
#    "Run the release gate on /path/to/unpacked/my-plugin. The live version is 1.3.0."
#    or, for a plugin that is not on WordPress.org yet:
#    "Run the release gate on /path/to/unpacked/my-plugin. This is the first submission."
```

(Use the folder your tool reads instead of `.claude/skills/`.)

You can also use one piece at a time:

- 📜 *"Review my plugin like the WordPress.org review team would."* → `wp-org-review`
- 🔐 *"Do a security audit of the AJAX handlers in includes/Ajax."* → `wp-security-audit`
- 🧪 *"Run all the automated checks on build/my-plugin."* → `wp-plugin-checks`
- 👀 *"Screenshot every admin screen of my plugin and check them for accessibility."* → `wp-fresh-eyes-walkthrough`
- ⚖️ *"Here is my release evidence. Is it ready?"* → `wp-release-critic`

## 📋 What the checks look like

`run-checks.sh` on a small test plugin with known problems:

```
PHPCS (WordPress)                FAIL     11 errors, 1 warnings: phpcs.txt
PHPCompatibility 7.4+            PASS     0 errors, 0 warnings
PHPStan level 5                  FAIL     1 findings: phpstan.txt
PHP 7.4 lint                     FAIL     2 problems: lint-php7.4.txt
PHP 8.4 lint                     PASS     every file parses, no deprecations
Plugin Check                     FAIL     4 errors, 8 warnings: plugin-check.csv
phpcs:ignore on security rules   PASS     none for escaping, SQL, POST nonces or input
Offloaded-content hosts          WARN     1 mentions: Plugin Check may reject them even in strings
Dangerous-function lists         WARN     host malware scanners flag lists like these
ClamAV                           PASS     0 detections
PHP Malware Finder               NOT RUN  set WRG_PMF to its phpmalwarefinder script

**FAIL:** 4 check(s) failed.
```

A check that could not run is reported as **NOT RUN**, never as clean, and the run ends INCOMPLETE.

## 💡 Lessons learned

The rules in these skills come from things that went wrong, or nearly did. A few of them:

- Plugin Check can skip its runtime checks and still say "No errors found".
- A `phpcs:ignore` is not a fix in the review team's eyes.
- `%i` in `$wpdb->prepare()` needs WordPress 6.2.
- A harmless list of function names can get a site suspended by its host's malware scanner.
- Screenshots can look fine while a screen reader user is stuck.

The full list, with what to do about each: [docs/lessons.md](docs/lessons.md).

## ❓ FAQ

**Does it change my code?**
The reviewers only read and report. The gate fixes only what you approve, and publishes nothing until you say so.

**Do I need Claude?**
No. Any of the seven tools above works. Claude Code also runs the reviewers as agents, side by side.

**Does it cost anything?**
wp-release-gate is free and open source (MIT). Your AI tool's own plan or usage costs still apply.

**Does it work for themes?**
Not yet. A theme release gate needs its own proven flow; contributions are welcome.

## 🎁 More free tools from the author

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="https://wordpress.org/plugins/wrensafe/"><img src="assets/products/wrensafe.png" alt="Wrensafe: free backup, restore and migration plugin for WordPress"></a>
      <p>🛡️ <b><a href="https://wordpress.org/plugins/wrensafe/">Wrensafe</a></b>: a free WordPress plugin to back up, restore and migrate sites, with checks at every step. Every Wrensafe release goes through this gate.</p>
      <p><a href="https://wordpress.org/plugins/wrensafe/"><b>Get it free on WordPress.org →</b></a></p>
    </td>
    <td width="50%" valign="top">
      <a href="https://chromewebstore.google.com/detail/random-auto-reload-auto-r/gckailjhecgadihdihkhljijhbednbef"><img src="assets/products/random-auto-reload.png" alt="Random Auto Reload: free Chrome extension that auto refreshes pages at random intervals"></a>
      <p>🔄 <b><a href="https://chromewebstore.google.com/detail/random-auto-reload-auto-r/gckailjhecgadihdihkhljijhbednbef">Random Auto Reload</a></b>: a free Chrome extension that refreshes pages at random or exact intervals, and alerts you when text appears or disappears. Your settings stay on your device.</p>
      <p><a href="https://chromewebstore.google.com/detail/random-auto-reload-auto-r/gckailjhecgadihdihkhljijhbednbef"><b>Add it free to Chrome →</b></a></p>
    </td>
  </tr>
</table>

## 🤝 Contributing

Issues and pull requests are welcome, especially from people who ship plugins on WordPress.org.

- The reviewer instructions live in `skills/<name>/SKILL.md`. The Claude Code agents in `agents/` are built from
  them: after editing a skill, run `node scripts/build-agents.mjs`.
- Keep every rule tied to something real: a guideline, a review-team request, a tool's behaviour or a bug it
  catches.
- Themes are not covered yet. A theme release gate needs its own proven flow; contributions are welcome.

If wp-release-gate saved you a round with the review team, a ⭐ on GitHub helps other plugin developers find it.

## 📄 License

[MIT](LICENSE). Use it, change it, ship better plugins.

## 👤 Author

**Husnain Gohar** · WordPress developer, maker of [Wrensafe](https://wordpress.org/plugins/wrensafe/) ·
[husnaingohar.com](https://husnaingohar.com) · [GitHub](https://github.com/oyegohar)
