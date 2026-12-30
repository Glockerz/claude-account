# Claude account switcher for Windows

Have two Claude accounts? This lets you swap between them in the **Claude desktop app** without typing your login every time.

You open a small menu, type a number, and Claude restarts on the other account.

> **This is a beta.** It hasn't been tried with the real Claude app and real accounts yet. If something goes wrong, you may have to sign in again.
>
> Unofficial: not made or supported by Anthropic. Using Linux? Go to the [`main` branch](https://github.com/Glockerz/claude-account/tree/main).

## Start here

| I want to... | Go to |
|---|---|
| Set it up for the first time | [Step 1: Install](#step-1-install), then steps 2 and 3 |
| Switch accounts | [Step 3: Switch](#step-3-switch-accounts) |
| Add a login file I already have | [Add a login file](#add-a-login-file) |
| Fix a problem | [Fixing problems](#fixing-problems) |
| Get the newest version | [Update](#update) |
| Remove it | [Uninstall](#uninstall) |

**You need** Windows 10 or 11 and the [Claude desktop app](https://claude.com/download). Open Claude and sign in once before you start. You don't need administrator rights or any other software.

---

## Step 1: Install

1. **[Click here to download the ZIP](https://github.com/Glockerz/claude-account/releases/download/windows-v1.0.0-beta.4/claude-account-windows.zip)**.
2. Open your **Downloads** folder.
3. Right-click **claude-account-windows** and choose **Extract All**, then click **Extract**.
   *Don't skip this. The installer doesn't work from inside the ZIP.*
4. In the folder that opens, go into **claude-account-windows** and double-click **install** (it may show as `install.cmd`).
5. If Windows warns you, click **More info**, then **Run anyway**. On a smaller warning, click **Run**.
   *Windows does this for files from the internet. The scripts are plain text, so you can read them first.*
6. A black window says `Installed.` Press any key to close it.

✅ **It worked if** you have a new **Claude accounts** shortcut on your desktop. You can delete the ZIP and the extracted folder.

---

## Step 2: Add your accounts

You only do this once. Keep both logins handy.

### If Claude is already signed in

**Save your first account**

1. Finish anything Claude is working on. Claude is about to close.
2. Double-click **Claude accounts** on your desktop.
3. Type `add` and press **Enter**.
4. It asks which account this is:
   - If it shows the right email, press **Enter**.
   - If not, type the email and press **Enter**.
5. Claude closes, then opens on its **sign-in screen**.

> **The sign-in screen is supposed to appear.** Your first account is saved. Claude is now waiting for your second one.

**Save your second account**

6. Leave the black window open. In Claude, sign in to your **second** account.
7. Click back on the black window and press **Enter**.
8. Tell it which account this is, the same way as before.

✅ **It worked if** the window lists both accounts:

```
1. alice@example.com
2. bob@work.com  (current)
```

### If Claude is on its sign-in screen

1. Double-click **Claude accounts**, type `add` and press **Enter**.
2. It says it can't see a signed-in account. That's fine, there's nothing to save yet.
3. Sign in to Claude. *The window says "your OTHER account", but any account is fine here.*
4. Go back to the black window, press **Enter**, and type the account's email if it asks.

That's one account saved. Now follow [If Claude is already signed in](#if-claude-is-already-signed-in) to add the next.

### Changed your mind?

Type `undo` in the black window instead of pressing Enter. Your first account comes back.

### Want a third account?

Run `add` again. You can save as many as you like.

> ⚠️ **Don't use "Log out" in Claude to change accounts.** It can cancel the login you saved. Always use this tool instead.

---

## Step 3: Switch accounts

1. Finish anything Claude is working on.
2. Double-click **Claude accounts**. You'll see something like this:

   ```
   1. alice@example.com
   2. bob@work.com  (current)
   ```

3. Type the number of the account you want and press **Enter**.

✅ **It worked if** the window says `Switched to alice@example.com.` and Claude opens again on that account.

**From inside Claude:** in the **Code** tab, type `/desktop-account` and pick an account. To go straight to one, type `/desktop-account 2`. If the command is missing, quit Claude and open it again.

**Out of usage?** Use the desktop shortcut. `/desktop-account` needs some usage left to run; the shortcut doesn't.

---

## Add a login file

**Most people can skip this.** It's for when you already have a saved login file, for example from the [Linux version](https://github.com/Glockerz/claude-account/tree/main).

> **Login files only work for Claude in the terminal** (where you type `claude` in a black window). They can't sign in the desktop app. For the desktop app, use `add`.

You don't have to be signed in to anything first.

1. Double-click **Claude accounts**, type `import` and press **Enter**.
2. A file picker opens. Choose your file, such as `alice@example.com.json`, and click **Open**.
3. It says `Added alice@example.com`.
4. It asks whether to switch the terminal to it now. Type `y` for yes, or press **Enter** for no.

Added logins get their own list in the menu. Type `t1` or `t2` to switch the terminal, then close `claude` and start it again:

```
Terminal logins:
t1. alice@example.com
t2. bob@work.com
```

**Where is the file?** On the other computer, look in the `.claude/accounts` folder inside your home folder.

> ⚠️ **A login file is like a password.** Anyone who has it can use your account. Only add your own, and never send yours to anyone. Use each file on one computer only, or you may get signed out, and delete the copy in Downloads when you're done.

---

## Everything you can type

| Type this | What happens |
|---|---|
| `1`, `2`, ... | Switches Claude to that account |
| `bob` | Same, using any part of the email |
| `add` | Saves this account, then lets you add another |
| `undo` | Goes back to the login from before the last add or switch |
| `import` | Adds a login file for the terminal |
| `t1`, `t2`, ... | Switches the terminal to that login |
| `uninstall` | Removes this tool |
| just **Enter** | Closes the menu and changes nothing |

In Claude's Code tab, put `/desktop-account` in front, such as `/desktop-account add`. Only `uninstall` doesn't work there.

---

## Questions

**Will I lose my chats?**
No. The Code tab lists chats separately for each account, so they seem to disappear when you switch. They come back when you switch back.

**Will I lose my settings?**
MCP servers, extensions, skills and Claude Code settings are shared by all your accounts. A few app preferences, such as the theme, can be different on each.

**Do accounts share usage limits?**
No. Each account keeps its own plan and limits. Follow Anthropic's terms for every account you use.

**Does switching the desktop app switch the terminal too?**
No, they have separate logins. Use `1`, `2` for the app and `t1`, `t2` for the terminal.

**Can I use a short name instead of an email?**
Yes, such as `work`. Use letters, numbers and `@ . _ + -`, without spaces.

**Can I copy my saved accounts to another PC?**
Not the desktop app's. They only work on the PC and Windows user that saved them. Set it up again there.

---

## Fixing problems

**Something went wrong and I just want my old login back**
Open **Claude accounts**, type `undo` and press **Enter**. This goes back one step only.

**I typed `add` and only got Claude's sign-in screen**
That's normal. Sign in with your *other* account, then press **Enter** in the black window. To go back instead, type `undo`.

**Claude shows the sign-in screen after I switched**
That saved login has expired or was logged out. Sign in again. It's saved the next time you switch.

**Claude didn't open again**
Open it from the Start menu.

**The PC turned off during a switch**
Open **Claude accounts** and choose an account. It repairs your login first.

### If you see a message

| Message | What to do |
|---|---|
| `Can't find the Claude desktop app's data` | Open Claude, sign in once, then try again. |
| `I can't see a signed-in account in Claude` | If Claude is on its sign-in screen, sign in. If Claude shows you *are* signed in, close the window and [report it](https://github.com/Glockerz/claude-account/issues). |
| `Claude isn't signed in yet` | Finish signing in, wait a few seconds, press **Enter** again. |
| `Cowork is running` | Right-click the Claude icon by the clock and choose **Quit**. The icon may be behind the small **^** arrow. The switch then carries on by itself. |
| `Claude is still open` or `still using its files` | Nothing changed. Quit Claude from its icon by the clock, wait a few seconds, try again. |
| `No saved account matches` or `Matches more than one` | Type the account's number instead. |
| `That name is taken` | Type a different name. |
| `The saved login ... is incomplete` | [Remove that account](#rename-or-remove-one-account), then add it again. |
| `There is nothing to undo` | You haven't added or switched yet. |
| `That isn't a saved Claude login` | Pick a file named like `your@email.com.json` from a `.claude\accounts` folder. |
| `Couldn't tell which account the terminal is signed in to` | Nothing changed. Check your internet connection and try again. |

**Still stuck?** [Open an issue](https://github.com/Glockerz/claude-account/issues) with the message you got and your Claude version. **Never post anything from your `.claude\accounts` folder**, because it contains your logins.

### Rename or remove one account

1. Press the **Windows key + R**.
2. Paste `%USERPROFILE%\.claude\accounts` and press **Enter**.
3. Each **folder** is one saved desktop account. Rename the folder to rename the account, or delete it to forget the account.

The `.json` files there are terminal logins, in the same format as the Linux version. A `.bak` file is an older copy of one.

---

## Update

1. Download the newest Windows ZIP from the [releases page](https://github.com/Glockerz/claude-account/releases).
2. Extract it and run **install**, as in [Step 1](#step-1-install).

Your saved accounts are kept. See [what changed](CHANGELOG.md).

---

## Uninstall

1. Double-click **Claude accounts**, type `uninstall` and press **Enter**.
2. It asks whether to delete your saved logins too:
   - Press **Enter** to keep them, in case you install it again.
   - Type `y` and press **Enter** to delete them.

✅ **It worked if** the window says `Uninstalled.` and the shortcut is gone.

Claude stays installed, and you stay signed in to the account you're using. Terminal logins (the `.json` files) are always kept.

**Shortcut missing?** Download the ZIP again, extract it and double-click **uninstall**.

<details>
<summary><b>Remove it by hand, if the uninstaller won't run</b></summary>

Delete these:

1. The **Claude accounts** shortcut on your desktop.
2. These two folders. Press **Win + R**, paste a path and press Enter to open it, then delete the folder shown next to it:

| Open this | Delete this folder |
|---|---|
| `%USERPROFILE%` | `.claude-desktop-accounts` |
| `%USERPROFILE%\.claude\skills` | `desktop-account` |

3. To delete saved logins as well, open `%USERPROFILE%\.claude\accounts` and delete the folders named after your accounts.

**Don't delete the whole `.claude` folder.** It holds Claude Code's own settings and chats.

</details>

---

<details>
<summary><b>Technical details: how it works, privacy, tests and credits</b></summary>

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

### Running it from PowerShell

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\.claude-desktop-accounts\claude-desktop-account.ps1" bob
```

Use `list` in place of `bob` to only show the accounts.

</details>

## License

[MIT](LICENSE)
