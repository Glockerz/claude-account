# Changelog (Windows version)

## 1.0.0-beta.1 (2026-12-30)

First release for the Claude desktop app on Windows.

- Switch accounts from a desktop shortcut, or with `/desktop-account` in the app's Code tab.
- The current login is saved again before every switch, and put back if a switch fails or is interrupted.
- Logins are saved in `.claude\accounts`, named by email, the same place as the Linux version.
- Double-click installer and uninstaller; no administrator rights needed.

**Beta** because it hasn't been tried with the real Claude app and real accounts yet. If something goes wrong, please [open an issue](https://github.com/Glockerz/claude-account/issues).
