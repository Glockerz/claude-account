---
description: Switch Claude account — /account to pick, /account 2 to jump, /account save to add
argument-hint: "[number | save]"
allowed-tools: Bash(claude-account:*), AskUserQuestion
---
Arguments: "$ARGUMENTS"

Saved accounts right now:
!`claude-account 2>&1`

Do exactly this, with no other commentary:
- If the arguments are empty: call AskUserQuestion once, header "Account", question "Switch to which Claude account?", one option per saved account (up to 4), label = the email, description = "Account N", plus " — you're on this one" for the one marked (current). If there is only one saved account, skip the popup and tell the user to /login with the other account and then type /account save. When they pick, run `claude-account <that email>` (if they picked the current one, just say so).
- Otherwise run `claude-account $ARGUMENTS`.
Then reply in one line with the result. If it says "Switched to", add: "Type /exit, then run `claude` for a fresh chat on that account (or `claude -c` to keep this chat; Claude will ask once which account to use)."
