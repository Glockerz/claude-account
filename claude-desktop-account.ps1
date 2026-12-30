<#
claude-desktop-account - swap the Claude desktop app (Windows) between saved logins.

  claude-desktop-account              menu: pick an account
  claude-desktop-account list         show saved accounts
  claude-desktop-account add          save this login, then sign in to another one and save that too
  claude-desktop-account undo         put back the login from before the last add or switch
  claude-desktop-account <n|name>     switch (its number, or any part of its name)
  claude-desktop-account uninstall    remove this tool (asks before deleting saved logins)
  claude-desktop-account import       pick a terminal login file (<email>.json) and save it
  claude-desktop-account t1           switch the terminal version to saved login t1

Add -Detach to run it in its own window, so it survives the app closing.

Logins live in %USERPROFILE%\.claude\accounts\<email>. Login files are
copied as they are; only the account id in config.json is read. The current login
is re-saved before every switch. MCP config, extensions, the Cowork VM, local Code
sessions and the rest of ~\.claude are never touched.
Don't use "Log out" in the app to change accounts: that cancels the saved login.
#>
param([string]$Command = '', [switch]$Detach)
$ErrorActionPreference = 'Stop'

$Base     = Join-Path $env:USERPROFILE '.claude-desktop-accounts'
$Accounts = Join-Path (Join-Path $env:USERPROFILE '.claude') 'accounts'   # same place as the Linux version
$Last     = Join-Path $Base 'last-login'      # the login replaced by the last switch
$Journal  = Join-Path $Base 'switching.txt'   # exists only while files are being swapped
# What makes the app signed in as one account (undocumented, may change with app updates).
$LoginItems = 'config.json', 'Preferences', 'DIPS', 'DIPS-wal', 'SharedStorage', 'SharedStorage-wal',
    'InterestGroups', 'InterestGroups-wal', 'buddy-tokens.json', 'plan-usage-history.json',
    'cowork-enabled-cli-ops.json', 'Local Storage', 'Session Storage', 'Network', 'IndexedDB',
    'WebStorage', 'Shared Dictionary'

# --- the app ---------------------------------------------------------------

# The app has kept its data in three places; use the one written to last.
function Get-DataDir {
    $dirs = @(Join-Path $env:APPDATA 'Claude')
    $dirs += @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Packages') -Directory -Filter 'Claude_*' -ErrorAction SilentlyContinue |
        ForEach-Object { Join-Path (Join-Path (Join-Path $_.FullName 'LocalCache') 'Roaming') 'Claude' })
    $dirs += @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Claude-Data') -Directory -Filter 'claude_*' -ErrorAction SilentlyContinue |
        ForEach-Object { $_.FullName })
    $found = @($dirs | Where-Object {
        (Test-Path -LiteralPath (Join-Path $_ 'Local State')) -and
        -not (Get-ChildItem -LiteralPath $_ -Force -Filter '.user-data-left*')   # app moved out of here
    } | Sort-Object { (Get-Item -LiteralPath (Join-Path $_ 'Local State')).LastWriteTime } -Descending)
    if (-not $found) { throw "Can't find the Claude desktop app's data. Open the app and sign in once, then try again." }
    $found[0]
}

function Test-AppPath([string]$path) {
    # Claude Code itself is also called claude.exe; leave that alone.
    $path -match '\\claude\.exe$' -and $path -notmatch '\\claude-code\\' -and
        $path -match '\\WindowsApps\\Claude_|\\AnthropicClaude\\'
}
function Get-App { @(Get-Process -Name 'claude' -ErrorAction SilentlyContinue | Where-Object { Test-AppPath $_.Path }) }

function Test-Locked([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $false }
    try { [IO.File]::Open($path, 'Open', 'Read', 'None').Close(); $false } catch { $true }
}
function Test-VmRunning([string]$data) {
    [bool](Get-ChildItem (Join-Path $data 'vm_bundles') -Recurse -File -Filter '*.vhdx' -ErrorAction SilentlyContinue |
        Where-Object { Test-Locked $_.FullName })
}
function Wait-Until([scriptblock]$test, [int]$seconds) {
    for ($i = 0; $i -lt $seconds * 2; $i++) { if (& $test) { return $true }; Start-Sleep -Milliseconds 500 }
    [bool](& $test)
}

function Stop-App([string]$data) {
    if (Get-App) {
        Write-Host 'Closing Claude...'
        Get-App | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | ForEach-Object { [void]$_.CloseMainWindow() }
        if (-not (Wait-Until { -not (Get-App) } 4)) {
            # Closing the window can leave it in the tray. Killing it is fine unless the
            # Cowork VM is up: only a real Quit shuts that down.
            if (Test-VmRunning $data) {
                Write-Host 'Cowork is running. Right-click the Claude icon by the clock and choose Quit (waiting 2 minutes)...'
                if (-not (Wait-Until { -not (Get-App) } 120)) { throw 'Claude is still open. Nothing was changed.' }
            } else {
                Get-App | Stop-Process -Force -ErrorAction SilentlyContinue
            }
        }
    }
    # The Claude in Chrome helper can keep files open.
    Get-Process -Name 'chrome-native-host' -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -match 'claude' } | Stop-Process -Force -ErrorAction SilentlyContinue
    $cookies = Join-Path (Join-Path $data 'Network') 'Cookies'
    if (-not (Wait-Until { -not (Get-App) -and -not (Test-Locked $cookies) -and -not (Test-VmRunning $data) } 30)) {
        throw 'Claude is still using its files. Quit it from the tray icon and try again. Nothing was changed.'
    }
}

function Start-App {
    $id = Get-StartApps | Where-Object { $_.AppID -match '^Claude_[^!]+!' } | Select-Object -First 1
    $exe = Join-Path (Join-Path $env:LOCALAPPDATA 'AnthropicClaude') 'claude.exe'
    if ($id) { Start-Process explorer.exe "shell:AppsFolder\$($id.AppID)" }
    elseif (Test-Path -LiteralPath $exe) { Start-Process $exe }
    else { Write-Host 'Open Claude from the Start menu.' }
}

# --- saved logins ----------------------------------------------------------

# Id of the account signed in to a login folder, or '' when it is signed out.
function Get-AccountId([string]$dir) {
    $file = Join-Path $dir 'config.json'
    if (-not (Test-Path -LiteralPath $file)) { return '' }
    $c = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($c.'oauth:tokenCacheV2' -or $c.'oauth:tokenCache') { [string]$c.lastKnownAccountUuid } else { '' }
}
function Get-Saved {
    @(Get-ChildItem $Accounts -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*.new' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'config.json')) } | Sort-Object Name |
        ForEach-Object { [pscustomobject]@{ Name = $_.Name; Path = $_.FullName; Id = Get-AccountId $_.FullName } })
}

function Copy-Login([string]$from, [string]$to) {
    foreach ($item in $LoginItems) {
        $src = Join-Path $from $item
        if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $to $item) -Recurse -Force }
    }
}
function Move-Login([string]$from, [string]$to) {
    foreach ($item in $LoginItems) {
        $src = Join-Path $from $item
        if (Test-Path -LiteralPath $src) { Move-Item -LiteralPath $src -Destination (Join-Path $to $item) }
    }
}
function Remove-Login([string]$dir) {
    foreach ($item in $LoginItems) {
        $p = Join-Path $dir $item
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force }
    }
}

# Claude Code notes the signed-in account's email in ~\.claude.json; use it if it's this account.
# (Only that part is parsed: Windows PowerShell can't read the whole file when it lists a
# project under both C:\ and c:\.)
function Get-Email([string]$id) {
    $file = Join-Path $env:USERPROFILE '.claude.json'
    if (-not (Test-Path -LiteralPath $file)) { return '' }
    $m = [regex]::Match((Get-Content -LiteralPath $file -Raw -Encoding UTF8), '"oauthAccount"\s*:\s*(\{[^{}]*\})')
    if (-not $m.Success) { return '' }
    try { $a = $m.Groups[1].Value | ConvertFrom-Json } catch { return '' }
    if ($a.accountUuid -eq $id) { [string]$a.emailAddress } else { '' }
}

function Read-Name([string]$email) {
    while ($true) {
        $ask = if ($email) { "Email or name for the account signed in right now (Enter for $email)" }
               else { 'Email or name for the account signed in right now' }
        $n = (Read-Host $ask).Trim()
        if (-not $n) { $n = $email }
        if ($n -notmatch '^[A-Za-z0-9][A-Za-z0-9@._+-]*$' -or $n -match '^\d+$|\.new$|\.json$|\.$' -or $n -match '^t\d+$' -or $n -in 'add', 'list', 'import', 'undo', 'uninstall') {
            Write-Host 'Use letters, numbers and @ . _ + - (not only numbers, and not a command such as add or t1).'
        } elseif (Test-Path -LiteralPath (Join-Path $Accounts $n)) { Write-Host 'That name is taken.' }
        else { return $n }
    }
}

# Name for the live login: the saved one, or ask. '' when signed out.
function Get-CurrentName([string]$data) {
    $id = Get-AccountId $data
    if (-not $id) { return '' }
    $known = Get-Saved | Where-Object { $_.Id -eq $id } | Select-Object -First 1
    if ($known) { $known.Name } else { Read-Name (Get-Email $id) }
}

function Save-Login([string]$data, [string]$name) {
    $dest = Join-Path $Accounts $name
    $new = "$dest.new"
    if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force }
    [void](New-Item -ItemType Directory -Force $new)
    Copy-Login $data $new
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
    Move-Item -LiteralPath $new -Destination $dest
}

# Put the previous login back after a swap that failed or was cut off.
function Restore-Login {
    if (-not (Test-Path -LiteralPath $Journal)) { return }
    $step, $data = @(Get-Content -LiteralPath $Journal -Encoding UTF8)
    if ($step -eq 'copying') { Remove-Login $data }
    Move-Login $Last $data
    Remove-Item -LiteralPath $Journal
    Write-Host 'Put the previous login back.'
}

# Replace the live login with the one in $source ('' = signed out).
function Set-Login([string]$data, [string]$source) {
    if (Test-Path -LiteralPath $Last) { Remove-Item -LiteralPath $Last -Recurse -Force }
    [void](New-Item -ItemType Directory -Force $Last)
    try {
        Set-Content -LiteralPath $Journal -Value 'moving', $data -Encoding UTF8
        Move-Login $data $Last
        Set-Content -LiteralPath $Journal -Value 'copying', $data -Encoding UTF8
        if ($source) { Copy-Login $source $data }
        Remove-Item -LiteralPath $Journal
    } catch { $why = $_; Restore-Login; throw $why }
}

# --- terminal logins -------------------------------------------------------
# Claude Code in the terminal has its own login, one <email>.json per account in the same
# folder and format as the Linux version. The desktop app can't use these, or the reverse.

$TermLive = Join-Path (Join-Path $env:USERPROFILE '.claude') '.credentials.json'
$TermConf = Join-Path $env:USERPROFILE '.claude.json'

function Read-Json([string]$file) {
    if (-not (Test-Path -LiteralPath $file)) { return $null }
    Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
}
function Write-Text([string]$file, [string]$text) {
    [IO.File]::WriteAllText("$file.tmp", $text)   # UTF-8 without a BOM
    Move-Item -LiteralPath "$file.tmp" -Destination $file -Force
}
function Get-TermSaved {
    @(Get-ChildItem $Accounts -File -Filter '*.json' -ErrorAction SilentlyContinue | Sort-Object Name |
        ForEach-Object { [pscustomobject]@{ Name = $_.BaseName; Path = $_.FullName } })
}
function Test-Email([string]$s) { $s -match '^[A-Za-z0-9][A-Za-z0-9._+-]*@[A-Za-z0-9.-]+\.[A-Za-z]+$' }

function Save-Term([string]$email, $oauth, $account) {
    [void](New-Item -ItemType Directory -Force $Accounts)
    $dest = Join-Path $Accounts "$email.json"
    if (Test-Path -LiteralPath $dest) { Copy-Item -LiteralPath $dest "$dest.bak" -Force }
    if (-not $account) { $account = [pscustomobject]@{} }
    Write-Text $dest ([pscustomobject]@{ claudeAiOauth = $oauth; oauthAccount = $account } | ConvertTo-Json -Depth 20)
}

# Whose login is this? ~\.claude.json can name another account, so ask Anthropic first.
function Get-TermEmail($oauth) {
    foreach ($s in Get-TermSaved) {
        if ((Read-Json $s.Path).claudeAiOauth.refreshToken -eq $oauth.refreshToken) { return $s.Name }
    }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $p = Invoke-RestMethod 'https://api.anthropic.com/api/oauth/profile' -TimeoutSec 10 -Headers @{
            Authorization = "Bearer $($oauth.accessToken)"; 'anthropic-beta' = 'oauth-2025-04-20' }
        if (Test-Email $p.account.email) { return $p.account.email }
    } catch { }
    $e = (Get-TermAccount).emailAddress
    if (Test-Email $e) { $e } else { '' }
}
function Get-TermAccount {
    if (-not (Test-Path -LiteralPath $TermConf)) { return $null }
    $m = [regex]::Match((Get-Content -LiteralPath $TermConf -Raw -Encoding UTF8), '"oauthAccount"\s*:\s*(\{[^{}]*\})')
    if ($m.Success) { try { $m.Groups[1].Value | ConvertFrom-Json } catch { $null } }
}

# -Imported: the saved file was just picked, so it wins over a live login of the same account.
function Switch-Term($target, [switch]$Imported) {
    $slot = Read-Json $target.Path
    if (-not $slot.claudeAiOauth.refreshToken) { throw "The saved login '$($target.Name)' is incomplete." }
    $live = Read-Json $TermLive
    if (-not $live) { $live = [pscustomobject]@{} }
    if ($live.claudeAiOauth.refreshToken) {
        $email = Get-TermEmail $live.claudeAiOauth
        if (-not $email) { throw "Couldn't tell which account the terminal is signed in to. Nothing was changed." }
        if (-not ($Imported -and $email -eq $target.Name)) {
            $acct = Get-TermAccount
            if ($acct.emailAddress -ne $email) { $acct = (Read-Json (Join-Path $Accounts "$email.json")).oauthAccount }
            Save-Term $email $live.claudeAiOauth $acct
        }
        if ($email -eq $target.Name -and -not $Imported) { Write-Host "The terminal is already on $email."; return }
    }
    $live | Add-Member -NotePropertyName claudeAiOauth -NotePropertyValue $slot.claudeAiOauth -Force
    Write-Text $TermLive ($live | ConvertTo-Json -Depth 20)
    # Swap just the account part of ~\.claude.json, as text: the rest must stay as it is.
    if ($slot.oauthAccount.emailAddress -and (Test-Path -LiteralPath $TermConf)) {
        $new = '"oauthAccount": ' + ($slot.oauthAccount | ConvertTo-Json -Depth 20 -Compress)
        $text = Get-Content -LiteralPath $TermConf -Raw -Encoding UTF8
        $re = [regex]'"oauthAccount"\s*:\s*\{[^{}]*\}'
        if ($re.IsMatch($text)) { Write-Text $TermConf ($re.Replace($text, [Text.RegularExpressions.MatchEvaluator] { param($m) $new }, 1)) }
    }
    Write-Host "The terminal is now on $($target.Name). Close and reopen any running ``claude``."
}

function Select-File {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = 'Pick a saved Claude login'
    $dlg.Filter = 'Claude login (*.json)|*.json|All files (*.*)|*.*'
    $dlg.InitialDirectory = Join-Path $env:USERPROFILE 'Downloads'
    $top = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }   # keeps the picker in front
    try { if ($dlg.ShowDialog($top) -eq 'OK') { $dlg.FileName } else { '' } } finally { $top.Dispose(); $dlg.Dispose() }
}

function Import-Term {
    Write-Host 'Pick the login file in the window that opened...'
    $file = Select-File
    if (-not $file) { Write-Host 'Nothing picked.'; return }
    try { $j = Read-Json $file } catch { $j = $null }
    if (-not ($j.claudeAiOauth.accessToken -is [string] -and $j.claudeAiOauth.refreshToken -is [string])) {
        throw "That isn't a saved Claude login. Pick an <email>.json file from a .claude\accounts folder. Nothing was added."
    }
    $email = [string]$j.oauthAccount.emailAddress
    if (-not (Test-Email $email)) { $email = [IO.Path]::GetFileNameWithoutExtension($file) }
    while (-not (Test-Email $email)) { $email = (Read-Host 'Email of this account').Trim() }
    $dest = Join-Path $Accounts "$email.json"
    if ((Test-Path -LiteralPath $dest) -and (Read-Host "$email is already saved. Replace it? (y/N)") -ne 'y') { Write-Host 'Kept the saved one.'; return }
    Save-Term $email $j.claudeAiOauth $j.oauthAccount
    Write-Host "Added $email to $Accounts"
    if ((Read-Host 'Switch the terminal version to it now? (y/N)') -eq 'y') {
        Switch-Term ([pscustomobject]@{ Name = $email; Path = $dest }) -Imported
    }
}

# --- commands --------------------------------------------------------------

function Show-List([string]$data) {
    $id = Get-AccountId $data
    $saved = @(Get-Saved)
    for ($i = 0; $i -lt $saved.Count; $i++) {
        Write-Host ("{0}. {1}{2}" -f ($i + 1), $saved[$i].Name, $(if ($id -and $saved[$i].Id -eq $id) { '  (current)' }))
    }
    if ($id -and -not ($saved | Where-Object { $_.Id -eq $id })) {
        Write-Host "The account signed in now isn't saved yet; you'll name it on the next add or switch."
    }
}

function Show-Term {
    $t = @(Get-TermSaved)
    if ($t) { Write-Host "`nTerminal logins:" }
    for ($i = 0; $i -lt $t.Count; $i++) { Write-Host "t$($i + 1). $($t[$i].Name)" }
}

function Find-Term([string]$cmd) {
    $t = @(Get-TermSaved); $i = [int]$cmd.Substring(1)
    if ($i -lt 1 -or $i -gt $t.Count) { throw "There is no saved terminal login $cmd." }
    $t[$i - 1]
}

function Find-Account([string]$want) {
    $saved = @(Get-Saved)
    if ($want -match '^\d{1,4}$' -and [int]$want -ge 1 -and [int]$want -le $saved.Count) { return $saved[[int]$want - 1] }
    $hit = @($saved | Where-Object { $_.Name -eq $want })
    if (-not $hit) { $hit = @($saved | Where-Object { $_.Name.ToLower().Contains($want.ToLower()) }) }
    if ($hit.Count -eq 0) { throw "No saved account matches '$want'." }
    if ($hit.Count -gt 1) { throw "Matches more than one: $($hit.Name -join ', ')" }
    $hit[0]
}

function Invoke-Swap([string]$data, $target) {
    if ($target) {
        if (-not $target.Id) { throw "The saved login '$($target.Name)' is incomplete. Add that account again." }
        if ($target.Id -eq (Get-AccountId $data)) { Write-Host "Already on $($target.Name)."; return }
    }
    $name = Get-CurrentName $data
    Stop-App $data
    try {
        if ($name) { Save-Login $data $name }
        Set-Login $data $(if ($target) { $target.Path } else { '' })
    } finally { Start-App }
    if ($target) { Write-Host "Switched to $($target.Name)." }
}

function Invoke-Add([string]$data) {
    if (Get-AccountId $data) {
        Write-Host 'Step 1 of 2: save the account you are signed in to now.'
        Invoke-Swap $data $null
        Write-Host "`nSaved. Claude is opening on its sign-in screen: that's expected." -ForegroundColor Green
    } else {
        Write-Host "I can't see a signed-in account in Claude, so there is nothing to save first."
        Write-Host "If Claude does show you signed in, close this window and report it: nothing was changed."
        if (-not (Get-App)) { Start-App }
    }
    Write-Host 'Step 2 of 2: sign in to your OTHER account in Claude.'
    while ($true) {
        $a = (Read-Host "When you're signed in, press Enter here (or type undo to go back)").Trim()
        if ($a -eq 'undo') { Invoke-Undo $data; return }
        if (Get-AccountId $data) { break }
        Write-Host "Claude isn't signed in yet. If you just did it, wait a few seconds and press Enter again."
    }
    $name = Get-CurrentName $data
    Stop-App $data
    try { Save-Login $data $name } finally { Start-App }
    Write-Host "Saved $name. Claude is reopening. To switch, open this menu and type a number:`n"
    Show-List $data
}

function Invoke-Undo([string]$data) {
    if (-not (Test-Path -LiteralPath (Join-Path $Last 'config.json'))) { throw 'There is nothing to undo.' }
    Stop-App $data
    try {
        $back = "$Last.undo"
        if (Test-Path -LiteralPath $back) { Remove-Item -LiteralPath $back -Recurse -Force }
        Copy-Item -LiteralPath $Last -Destination $back -Recurse
        Set-Login $data $back
        Remove-Item -LiteralPath $back -Recurse -Force
    } finally { Start-App }
    Write-Host 'Put the previous login back.'
}

# Start again outside the app's process tree, which dies when the app closes.
function Start-Detached([string]$what) {
    if ($what -notmatch '^[A-Za-z0-9@._+-]+$') { throw 'Bad account name.' }
    $line = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" $what"
    $r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $line }
    if ($r.ReturnValue -ne 0) { throw "Couldn't open the switcher window (code $($r.ReturnValue))." }
    Write-Host 'Continuing in a new window.'
}

function Invoke-Main([string]$cmd) {
    # These work without the desktop app.
    if (-not $Detach -and $cmd -eq 'uninstall') { & (Join-Path $PSScriptRoot 'uninstall.ps1'); return }
    if (-not $Detach -and $cmd -eq 'import') { Import-Term; return }
    if (-not $Detach -and $cmd -match '^t\d{1,4}$') { Switch-Term (Find-Term $cmd); return }
    $data = ''
    try { $data = Get-DataDir } catch { if ($cmd -and $cmd -ne 'list') { throw }; Write-Host $_.Exception.Message }
    if ($cmd -eq 'list') { if ($data) { Show-List $data }; Show-Term; return }
    if ($Detach) {
        if ($cmd -match '^t\d{1,4}$') { [void](Find-Term $cmd) }
        elseif ($cmd -notin 'add', 'import', 'undo') { [void](Find-Account $cmd) }
        Start-Detached $cmd; return
    }
    if ($data -and (Test-Path -LiteralPath $Journal)) { Stop-App $data; Restore-Login }
    if (-not $cmd) {
        if ($data) { Show-List $data }
        Show-Term
        $cmd = (Read-Host "`nNumber to switch, 'add' for another account, 'undo' the last change, 'import' a login file, 'uninstall', Enter to cancel").Trim()
        if (-not $cmd) { return }
        if ($cmd -in 'import', 'uninstall' -or $cmd -match '^t\d{1,4}$') { Invoke-Main $cmd; return }
        if (-not $data) { throw 'Open the Claude desktop app and sign in once first.' }
    }
    if ($cmd -eq 'add') { Invoke-Add $data }
    elseif ($cmd -eq 'undo') { Invoke-Undo $data }
    else { Invoke-Swap $data (Find-Account $cmd) }
}

if ($MyInvocation.InvocationName -ne '.') {
    try { Invoke-Main $Command; if ($Command -ne 'list' -and -not $Detach) { Start-Sleep 4 } }
    catch {
        Write-Host $_.Exception.Message -ForegroundColor Red
        if ($Command -ne 'list' -and -not $Detach) { [void](Read-Host 'Press Enter to close') }
        exit 1
    }
}
