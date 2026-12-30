# claude-account for Windows

Switch the **Claude desktop app** between accounts without signing in every time. It can also switch the terminal version of Claude Code, and add login files with a file picker.

Pick an account from a menu. Claude closes, then opens again on that account.

> **Using Linux?** You want the [`main` branch](https://github.com/Glockerz/claude-account/tree/main).
>
> This is an unofficial tool, not made or supported by Anthropic.
>
> **This is a beta.** It hasn't been tried with the real Claude app and real accounts yet. If a switch goes wrong you may have to sign in again.

**Contents:** [What you need](#what-you-need) · [Install](#install) · [Set up your accounts](#set-up-your-accounts) · [Switch accounts](#switch-accounts) · [Add a login file](#add-a-login-file) · [All commands](#all-commands) · [Good to know](#good-to-know) · [Fixing problems](#fixing-problems) · [Update](#update) · [Uninstall](#uninstall) · [How it works](#how-it-works)

## What you need

- Windows 10 or 11
- The [Claude desktop app](https://claude.com/download), opened and signed in at least once

Nothing else. You don't need Python, Git or administrator rights.

## Install

1. **[Download claude-account-windows.zip](https://github.com/Glockerz/claude-account/releases/download/windows-v1.0.0-beta.4/claude-account-windows.zip)**.
2. Open your Downloads folder, right-click the ZIP and choose **Extract All**, then **Extract**. Don't skip this: the installer doesn't work from inside the ZIP.
3. Open the extracted folder until you see `install.cmd`, and double-click it.
4. If Windows shows a "Windows protected your PC" or "Open File" warning, that's because the file came from the internet. Every script here is plain text, so you can read it first. To continue, choose **More info > Run anyway**, or **Run**.
5. When the window says `Installed.`, press any key to close it.

You now have a **Claude accounts** shortcut on your desktop. You can delete the ZIP and the extracted folder.

## Set up your accounts

You do this once. The example uses `alice@example.com` and `bob@work.com`; yours will be your own emails.

1. Sign in to your **first** account in the Claude app, if you aren't already.
2. Double-click **Claude accounts**. Type `add` and press Enter.
3. It asks for the email or name of the account signed in right now. If it already shows the right email, just press Enter. Otherwise type the email and press Enter.
4. Claude closes and opens again **on its sign-in screen. That's supposed to happen:** your first login is saved, and Claude is ready for the second one. Leave the switcher window open.
5. Sign in to your **second** account in the Claude app.
6. Go back to the switcher window and press Enter. Give this account its email or name too.

Claude reopens once more, and both accounts are saved. From now on you switch without signing in.

**Changed your mind at the sign-in screen?** Type `undo` in the switcher window to get your first account back.

**More accounts?** Do the same again from step 2.

> **Never use "Log out" in the Claude app to change accounts.** It can cancel the login you saved. Use `add` instead.

## Switch accounts

### From the desktop shortcut

Double-click **Claude accounts**:

```
1. alice@example.com  (current)
2. bob@work.com

Number to switch, 'add' for another account, 'undo' the last change, 'import' a login file, 'uninstall', Enter to cancel: 2
```

Type the number and press Enter.

### From inside Claude

In the app's **Code** tab, type:

```
/desktop-account
```

Claude shows your accounts to pick from. To skip the menu, use `/desktop-account 2` or `/desktop-account bob`. If the command isn't there right after installing, quit and reopen Claude.

This way needs some usage left, because Claude runs the command. **If you've hit your limit, use the desktop shortcut**, which always works.

## Add a login file

If you already have a saved login file, such as `alice@example.com.json` from the [Linux version](https://github.com/Glockerz/claude-account/tree/main), you can add it without signing in again.

> **Login files only work with the terminal version of Claude Code** (typing `claude` in a terminal). The desktop app stores its login differently and locks it to one PC, so it can't use them. For the desktop app, use `add`.

1. Double-click **Claude accounts**, type `import` and press Enter.
2. A file picker opens. Choose the login file and click **Open**.
3. The login is copied to your `.claude\accounts` folder.
4. Type `y` to switch the terminal to it now, or press Enter to leave it for later.

Added logins appear in the menu under their own heading. Type `t1`, `t2` and so on to switch:

```
1. alice@example.com  (current)
2. bob@work.com

Terminal logins:
t1. alice@example.com
t2. bob@work.com
```

Then close any running `claude` and start it again. The terminal login you switch away from is saved first, so you can switch back.

**Where do I find the file?** On the other computer, in `.claude/accounts` inside your home folder. A `.credentials.json` file from the `.claude` folder works too; it asks for the email.

- **A login file is as good as your password.** Anyone who has it can use your account. Only add your own logins, and never send yours to anyone or post it online.
- **Use each file on one computer.** Logins renew themselves, so if two computers share one, either can get signed out. Delete leftover copies, including the one in Downloads.

## All commands

| In the shortcut's menu | In the Code tab | What it does |
|---|---|---|
| (just open it) | `/desktop-account` | Shows your accounts |
| `2` | `/desktop-account 2` | Switches to account number 2 |
| `bob` | `/desktop-account bob` | Switches by email; any part of it is enough |
| `add` | `/desktop-account add` | Saves this account, then lets you sign in to another and saves that |
| `undo` | `/desktop-account undo` | Puts back the login from before the last add or switch |
| `import` | `/desktop-account import` | Opens a file picker to add a terminal login file |
| `t1` | `/desktop-account t1` | Switches the terminal version to that login |
| `uninstall` | | Removes this tool; asks before deleting saved logins |
| Enter | | Closes the menu without changing anything |

You can also run it from PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\.claude-desktop-accounts\claude-desktop-account.ps1" bob
```

Use `list` in place of `bob` to only show the accounts.

You can use a short name such as `work` instead of an email. **Names** can use letters, numbers and `@ . _ + -`, with no spaces, and can't be only numbers or a command such as `add` or `t1`.

## Good to know

- **Let Claude finish first.** Switching closes the app, which stops any reply or Code task in progress.
- **Code chats are listed per account.** While you're on one account, the Code sidebar doesn't show the other's chats. They come back when you switch back.
- **Some app preferences, such as the theme, can differ** between accounts.
- **These stay the same for every account:** MCP servers in `claude_desktop_config.json`, extensions, and your `.claude` folder with its skills and settings.
- **The desktop app and the terminal version have separate logins.** Switching one doesn't switch the other.
- **Each account keeps its own usage limits and plan.** Follow Anthropic's terms for every account you use.

## Fixing problems

**`add` just shows me the Claude sign-in screen**
That's the second half of adding an account: sign in with your *other* account there, then press Enter in the switcher window. To go back instead, open **Claude accounts** and type `undo`.

**"I can't see a signed-in account in Claude"**
If Claude is on its sign-in screen, just sign in. If it does show you signed in, nothing was changed; please [open an issue](https://github.com/Glockerz/claude-account/issues) with your Claude version.

**"Can't find the Claude desktop app's data"**
Open the Claude app, sign in, then try again.

**"Cowork is running. Right-click the Claude icon by the clock and choose Quit"**
Do what it says; the switch then continues by itself. The icon may be behind the small **^** arrow next to the clock.

**"Claude is still open" or "Claude is still using its files"**
Nothing was changed. Quit Claude from its icon by the clock, wait a few seconds and try again. If Claude was started as administrator, quit it yourself first.

**"No saved account matches" or "Matches more than one"**
Open the menu to see the exact names, or use the number.

**"That isn't a saved Claude login"**
Pick an `<email>.json` file from a `.claude\accounts` folder. Other `.json` files won't work.

**"The saved login is incomplete"**
Delete that account's folder (see below), then use `add` to save it again.

**Claude opens on the sign-in screen after switching**
That saved login expired or was logged out. Sign in again; the new login is saved on your next switch.

**Claude didn't open again**
Open it from the Start menu. The switch itself is already done if the window said `Switched to`.

**The PC crashed or lost power during a switch**
Open **Claude accounts** again. It puts the previous login back before doing anything else.

**It stopped working after a Claude update**
Anthropic doesn't document where the app keeps its login, so an update can break this. Please [open an issue](https://github.com/Glockerz/claude-account/issues) with the error text and your Claude version. **Never post files from the saved logins folder.**

### Rename or remove a saved account

Press **Win + R**, paste this and press Enter:

```
%USERPROFILE%\.claude\accounts
```

Each folder is one saved account:

```
.claude\accounts\
    alice@example.com\
    bob@work.com\
```

This is the same place, named the same way, as the [Linux version](https://github.com/Glockerz/claude-account/tree/main). That one saves a single `<email>.json` file per account; the desktop app's login is several files, so here each account is a folder. The `.json` files next to them are logins for the terminal version, in the same format as on Linux. A `.bak` file is the previous copy of one. Rename the folder to rename the account, following the name rules above, or delete it to forget the account.

## Update

Download the newest Windows ZIP from the [releases page](https://github.com/Glockerz/claude-account/releases) and run its `install.cmd`. Your saved accounts are kept. The [changelog](CHANGELOG.md) lists what changed.

## Uninstall

1. Double-click **Claude accounts**, type `uninstall` and press Enter.
2. It asks whether to delete the saved logins too:
   - **Press Enter** to keep them. If you install again later, your accounts are still there.
   - **Type `y`** to delete them. You'd have to sign in to each account again.
3. When it says `Uninstalled.`, you're done.

Claude itself isn't removed, and you stay signed in to the account you're using now.

If the shortcut is gone or doesn't work, run `uninstall.cmd` from the ZIP instead. It does the same thing.

**What gets removed:** the desktop shortcut, the `/desktop-account` command and the switcher. With `y`, also the desktop app's saved logins and the copy kept for `undo`.

**What's never removed:** logins for the terminal version (the `.json` files in `.claude\accounts`). Delete those yourself if you don't want them.

### Remove it by hand

If the uninstaller won't run, delete these:

1. The **Claude accounts** shortcut on your desktop.
2. These two folders. Press **Win + R**, paste a path and press Enter to open it, then delete the folder shown next to it:

| Open this | Delete this folder |
|---|---|
| `%USERPROFILE%` | `.claude-desktop-accounts` |
| `%USERPROFILE%\.claude\skills` | `desktop-account` |

3. To delete saved logins as well, open `%USERPROFILE%\.claude\accounts` and delete the folders named after your accounts.

**Don't delete the whole `.claude` folder.** It holds Claude Code's own settings and chats.

## How it works

The app keeps its login in a handful of files. On each switch, the tool:

1. closes the app;
2. saves the current login again, so refreshed tokens aren't lost;
3. moves the current login files aside, and copies in the ones for the account you picked;
4. opens the app.

If step 3 fails, the previous login is put back. The login it replaced is also kept in `last-login` until the next switch.

| What | Where |
|---|---|
| Saved logins, one folder per account | `%USERPROFILE%\.claude\accounts\<email>` |
| The script and `last-login` | `%USERPROFILE%\.claude-desktop-accounts` |
| The `/desktop-account` command | `%USERPROFILE%\.claude\skills\desktop-account` |
| The app's data, depending on version | `%LOCALAPPDATA%\Claude-Data\claude_*`, `%LOCALAPPDATA%\Packages\Claude_*\LocalCache\Roaming\Claude` or `%APPDATA%\Claude` |

### Privacy and security

- Your logins are never sent to anyone but Anthropic. The only network request is made when you switch the terminal version: it asks Anthropic which account the current login belongs to. Switching the desktop app makes none.
- It never prints your tokens. From the desktop app's login files it reads only the account ID and whether you're signed in.
- **Treat `.claude\accounts` and `.claude-desktop-accounts` like passwords.** Don't share, sync or upload them. Take care if you back up your `.claude` folder or keep it in Git. Other programs running as your Windows user can read them, just like the app's own data.
- Saved logins only work for the same Windows user on the same PC, so copying them to another computer won't sign you in there.

### Tests

`tests/test.ps1` checks the switching logic with fake accounts. `tests/e2e.ps1` runs the installer and real switches against a stand-in app. GitHub runs both on Windows, using Windows PowerShell 5.1, for every change. They don't use the real Claude app or real accounts.

### Credits

Where the app stores its login was worked out with help from these projects: [nyxon-tech/claude-switcher](https://github.com/nyxon-tech/claude-switcher), [msharifi99/claude-switcher](https://github.com/msharifi99/claude-switcher) and [nlimper/claude-account-switcher](https://github.com/nlimper/claude-account-switcher).

## License

[MIT](LICENSE)
