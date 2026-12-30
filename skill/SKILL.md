---
name: desktop-account
description: Switch the Claude desktop app to another saved account - /desktop-account to pick, /desktop-account 2 to jump, /desktop-account add to add one, /desktop-account import to add a login file
argument-hint: "[number | name | add | import]"
disable-model-invocation: true
---
Arguments: "$ARGUMENTS"

The switcher (run it with PowerShell):
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$HOME/.claude-desktop-accounts/claude-desktop-account.ps1"`

Do exactly this, with no other commentary:
- If the arguments are empty: run it with `list`, then call AskUserQuestion once, header "Account", question "Switch the desktop app to which account?", one option per saved desktop account (up to 3, skipping the current one and the Terminal logins) plus "Add another account". Use the pick as the argument below ("add" for adding).
- Then run it with that one argument followed by `-Detach`. Only pass an argument made of letters, numbers and @ . _ + -
- Reply with one line: the script's output. The rest happens in the window that opens. For add or a switch, the app closes itself a few seconds later.
