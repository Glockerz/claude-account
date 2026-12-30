# Changelog (Windows version)

## 1.0.0-beta.4 (2026-12-30)

- Type `uninstall` in the menu to remove the tool; the ZIP is no longer needed.
- Full uninstall steps in the README, including by hand.

## 1.0.0-beta.3 (2026-12-30)

- `add` now walks you through both accounts in one go, and says that the sign-in screen is expected.
- `add` no longer signs you out if it can't find a login to save first.
- New `undo`: puts back the login from before the last add or switch.

## 1.0.0-beta.2 (2026-12-30)

- New `import`: pick a saved login file (`<email>.json`) and it's added to `.claude\accounts`.
- The terminal version of Claude Code can be switched too, with `t1`, `t2` and so on. Login files only work there, not in the desktop app.

## 1.0.0-beta.1 (2026-12-30)

First release for the Claude desktop app on Windows.

- Switch accounts from a desktop shortcut, or with `/desktop-account` in the app's Code tab.
- The current login is saved again before every switch, and put back if a switch fails or is interrupted.
- Logins are saved in `.claude\accounts`, named by email, the same place as the Linux version.
- Double-click installer and uninstaller; no administrator rights needed.

**Beta** because it hasn't been tried with the real Claude app and real accounts yet. If something goes wrong, please [open an issue](https://github.com/Glockerz/claude-account/issues).
