# claude-account

Switch between multiple Claude Code logins without re-authenticating. Saves OAuth tokens per account and swaps them instantly.

## Why

Claude Code stores one login at a time. If you have a personal and a work account (or multiple accounts for any reason), you'd normally `/login` and re-authenticate every time you switch. This tool saves each login so you can swap in one command.

## Install

### 1. The CLI tool

Copy `claude-account` somewhere on your PATH and make it executable:

```bash
cp claude-account ~/.local/bin/
chmod +x ~/.local/bin/claude-account
```

Requires Python 3.6+ (no dependencies beyond the standard library).

### 2. The slash command (optional)

Copy `account.md` into your Claude Code commands directory for an interactive `/account` prompt inside Claude Code:

```bash
mkdir -p ~/.claude/commands
cp account.md ~/.claude/commands/account.md
```

Then inside Claude Code you can type `/account` to get a picker.

### 3. The no-usage hook (recommended)

The slash command needs Claude to run it, so it fails when the account you're on has no usage left: exactly when you want to switch. This hook handles `/account …` (or `acct …`) locally, before anything is sent to Claude, so switching always works.

Requires `jq`.

```bash
cp account-hook.sh ~/.claude/account-hook.sh
chmod +x ~/.claude/account-hook.sh

# Add it to ~/.claude/settings.json (keeps your existing settings)
cd ~/.claude && cp settings.json settings.json.bak 2>/dev/null || echo '{}' > settings.json.bak
jq '.hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) + [{"hooks":[{"type":"command","command":"~/.claude/account-hook.sh","timeout":30}]}])' \
  settings.json.bak > settings.json
```

Open `/hooks` once or restart Claude Code to load it. Then:

```
/account          # list saved accounts (no usage needed)
/account 2        # switch (no usage needed)
acct 2            # same thing, if your version sends slash commands past the hook
```

Without the hook you can also switch with no usage by running the CLI from the prompt: `! claude-account 2`.

## Usage

### Save the account you're currently logged into

```
claude-account save
```

Do this once per account. Log in with `/login` inside Claude Code, then run `claude-account save` to remember it.

### List saved accounts

```
claude-account
```

Shows all saved accounts with numbers. The active one is marked `(current)`.

```
1. alice@example.com  (current)
2. bob@work.com
```

### Switch accounts

By number:

```
claude-account 1
```

By email (partial match):

```
claude-account bob
claude-account work.com
```

After switching, exit and restart Claude Code for the new account to take effect:

```
claude-account 2
# Switched to bob@work.com (from alice@example.com).

claude        # fresh chat on the new account
claude -c     # keep the current chat (Claude will ask which account to use)
```

### Inside Claude Code

If you installed the slash command:

```
/account          # interactive picker
/account save     # save current login
/account 2        # switch by number
```

With the hook installed, `/account` prints the list instead of a picker, and none of these use any usage.

## How it works

- **Credentials file**: `~/.claude/.credentials.json` holds the active OAuth token.
- **Account config**: `~/.claude.json` holds the active account profile.
- **Saved slots**: `~/.claude/accounts/<email>.json` stores each account's token and profile.

When you switch:
1. The current account's token is re-saved first (so any refreshed tokens aren't lost).
2. The target account's token is written into the credentials file.
3. The target account's profile is written into the config file.

Only the Claude OAuth login is swapped. MCP server configs, settings, and everything else stay untouched.

## Setup walkthrough

```bash
# Log into your first account in Claude Code
# (inside Claude Code): /login

# Save it
claude-account save
# Saved alice@example.com.

# Log into your second account
# (inside Claude Code): /login

# Save it
claude-account save
# Saved bob@work.com.

# Now you can switch freely
claude-account
# 1. alice@example.com
# 2. bob@work.com  (current)

claude-account 1
# Switched to alice@example.com (from bob@work.com).
```

## Security

- Saved tokens are stored with `0600` permissions (owner-read/write only), same as Claude's own credentials file.
- The `accounts/` directory is created with `0700` permissions.
- Tokens are written atomically via a temp file + rename to prevent partial writes.

## License

MIT
