<#
claude-desktop-account - swap the Claude desktop app (Windows) between saved logins.

  claude-desktop-account              menu: pick an account
  claude-desktop-account list         show saved accounts
  claude-desktop-account add          keep this login and open the sign-in screen for another one
  claude-desktop-account <n|name>     switch (its number, or any part of its name)

Add -Detach to run add/switch in its own window, so it survives the app closing.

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
        if ($n -notmatch '^[A-Za-z0-9][A-Za-z0-9@._+-]*$' -or $n -match '^\d+$|\.new$|\.json$|\.$' -or $n -in 'add', 'list') {
            Write-Host 'Use letters, numbers and @ . _ + - (not only numbers).'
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
    else { Write-Host 'Claude is opening signed out. Sign in with the other account; you will name it on the next switch.' }
}

# Start again outside the app's process tree, which dies when the app closes.
function Start-Detached([string]$what) {
    if ($what -notmatch '^[A-Za-z0-9@._+-]+$') { throw 'Bad account name.' }
    $line = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" $what"
    $r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $line }
    if ($r.ReturnValue -ne 0) { throw "Couldn't open the switcher window (code $($r.ReturnValue))." }
    Write-Host 'Switching in a new window. Claude will close and reopen.'
}

function Invoke-Main([string]$cmd) {
    $data = Get-DataDir
    if ($cmd -eq 'list') { Show-List $data; return }
    if ($Detach) {
        if ($cmd -ne 'add') { [void](Find-Account $cmd) }
        Start-Detached $cmd; return
    }
    if (Test-Path -LiteralPath $Journal) { Stop-App $data; Restore-Login }
    if (-not $cmd) {
        Show-List $data
        $cmd = (Read-Host "`nNumber to switch, 'add' for another account, Enter to cancel").Trim()
        if (-not $cmd) { return }
    }
    if ($cmd -eq 'add') { Invoke-Swap $data $null } else { Invoke-Swap $data (Find-Account $cmd) }
}

if ($MyInvocation.InvocationName -ne '.') {
    try { Invoke-Main $Command; if ($Command -ne 'list' -and -not $Detach) { Start-Sleep 2 } }
    catch {
        Write-Host $_.Exception.Message -ForegroundColor Red
        if ($Command -ne 'list' -and -not $Detach) { [void](Read-Host 'Press Enter to close') }
        exit 1
    }
}
