# Runs on any OS with fake data folders; the app itself is stubbed.
$ErrorActionPreference = 'Stop'
$t = Join-Path ([IO.Path]::GetTempPath()) ("cda-" + [guid]::NewGuid())
$env:USERPROFILE = Join-Path $t 'u'; $env:APPDATA = Join-Path $t 'r'; $env:LOCALAPPDATA = Join-Path $t 'l'
. (Join-Path (Split-Path $PSScriptRoot) 'claude-desktop-account.ps1')
$script:log = @(); $script:answers = @()
function Stop-App { $script:log += 'stop' }
function Start-App { $script:log += 'start' }
function Read-Host { $a, $script:answers = $script:answers; if ($null -eq $a) { throw 'unexpected prompt' }; $a }
$script:n = 0
function Check($ok, $what) { $script:n++; if (-not $ok) { throw "FAIL: $what" }; "ok $what" }
function Throws($sb) { try { & $sb | Out-Null; $false } catch { $true } }
function Login($dir, $id, $tok) {
    [void](New-Item -ItemType Directory -Force (Join-Path $dir 'Network'), (Join-Path $dir 'IndexedDB'))
    Set-Content (Join-Path $dir 'config.json') "{`"lastKnownAccountUuid`":`"$id`",`"oauth:tokenCacheV2`":`"$tok`"}"
    Set-Content (Join-Path (Join-Path $dir 'Network') 'Cookies') $tok
}
function Cookie($dir) { Get-Content (Join-Path (Join-Path $dir 'Network') 'Cookies') }
try {
    [void](New-Item -ItemType Directory -Force $Accounts); Set-Content (Join-Path $Accounts 'main+1@x.com.json') 'terminal login'
    # old package folder the app moved out of, plus the live one
    $old = Join-Path $env:LOCALAPPDATA 'Packages/Claude_x/LocalCache/Roaming/Claude'
    $d = Join-Path $env:LOCALAPPDATA 'Claude-Data/claude_x'
    Login $old 'stale' 's'; Login $d 'A' 'a1'
    Set-Content (Join-Path $d 'Local State') 'key'; Set-Content (Join-Path $d 'claude_desktop_config.json') 'mcp'
    Set-Content (Join-Path $old 'Local State') 'key'; Set-Content (Join-Path $old '.user-data-left.claude_x') ''
    Check ((Get-DataDir) -eq (Get-Item $d).FullName) 'finds the live data folder, skips the abandoned one'

    Set-Content (Join-Path $env:USERPROFILE '.claude.json') '{"projects":{"C:/x":{},"c:/x":{}},"oauthAccount":{"accountUuid":"A","emailAddress":"main+1@x.com"}}'
    Check ((Get-Email 'A') -eq 'main+1@x.com' -and (Get-Email 'B') -eq '') 'email is only used for the account it belongs to'
    $script:answers = @('12', 'bad name', '')
    Invoke-Main 'add' | Out-Null
    Check (-not (Test-Path (Join-Path $d 'config.json'))) 'add signs the app out'
    Check ((Cookie (Join-Path $Accounts 'main+1@x.com')) -eq 'a1') 'add saved the first login, rejecting bad names'
    Check (($script:log -join ',') -eq 'stop,start') 'app closed before and reopened after'

    Login $d 'B' 'b1'; $script:answers = @('alt')
    Invoke-Main 'main' | Out-Null
    Check ((Cookie $d) -eq 'a1' -and (Get-AccountId $d) -eq 'A') 'switch restores main'
    Check ((Cookie (Join-Path $Accounts 'alt')) -eq 'b1') 'second login was named and saved'

    Login $d 'A' 'a2'
    Invoke-Main '1' | Out-Null
    Check ((Cookie $d) -eq 'b1') 'switch by number'
    Check ((Cookie (Join-Path $Accounts 'main+1@x.com')) -eq 'a2') 'refreshed token was re-saved'
    Check ((Get-Content (Join-Path $Accounts 'main+1@x.com.json')) -eq 'terminal login' -and @(Get-Saved).Count -eq 2) 'terminal logins in the same folder are left alone'
    Check ((Get-Content (Join-Path $d 'Local State')) -eq 'key' -and (Get-Content (Join-Path $d 'claude_desktop_config.json')) -eq 'mcp') 'key and MCP config untouched'

    $script:log = @(); Invoke-Main 'alt' | Out-Null
    Check ($script:log.Count -eq 0) 'already on it: app is left open'
    Check (Throws { Invoke-Main 'nope' }) 'unknown name refused'
    Check (Throws { Invoke-Main 'a' }) 'ambiguous name refused'

    # copy fails half way
    $real = ${function:Copy-Login}
    function Copy-Login($from, $to) { if ($to -eq $d) { Set-Content (Join-Path $d 'config.json') 'junk'; throw 'disk full' }; & $real $from $to }
    Check (Throws { Invoke-Main 'main' }) 'failed copy is reported'
    Check ((Cookie $d) -eq 'b1' -and (Get-AccountId $d) -eq 'B' -and -not (Test-Path $Journal)) 'failed copy rolls back'
    Set-Item function:Copy-Login $real

    # killed half way: journal left behind
    Remove-Item $Last -Recurse -Force; [void](New-Item -ItemType Directory $Last)
    Move-Login $d $Last; Set-Content $Journal 'copying', $d; Set-Content (Join-Path $d 'config.json') '{}'
    Invoke-Main 'alt' | Out-Null
    Check ((Cookie $d) -eq 'b1' -and (Get-AccountId $d) -eq 'B') 'interrupted switch is repaired on the next run'

    # signed out in the app: must not overwrite the good saved login
    Set-Content (Join-Path $d 'config.json') '{"lastKnownAccountUuid":"B"}'
    Invoke-Main 'main' | Out-Null
    Check ((Cookie $d) -eq 'a2' -and (Get-AccountId (Join-Path $Accounts 'alt')) -eq 'B') 'signed-out state never replaces a saved login'

    Check (Test-AppPath 'C:\Program Files\WindowsApps\Claude_2.1_x64__pzs8sxrjxfjjc\app\Claude.exe') 'store app matched'
    Check (Test-AppPath 'C:\Users\u\AppData\Local\AnthropicClaude\app-1.2\claude.exe') 'classic app matched'
    Check (-not (Test-AppPath 'C:\Users\u\AppData\Local\Claude-Data\claude_x\claude-code\2.1\claude.exe')) 'Claude Code worker ignored'
    Check (-not (Test-AppPath 'C:\Users\u\.local\bin\claude.exe')) 'CLI ignored'
    "$script:n checks passed"
} finally { Remove-Item $t -Recurse -Force -ErrorAction SilentlyContinue }
