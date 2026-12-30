# Runs on any OS with fake data folders; the app itself is stubbed.
$ErrorActionPreference = 'Stop'
$t = Join-Path ([IO.Path]::GetTempPath()) ("cda-" + [guid]::NewGuid())
$env:USERPROFILE = Join-Path $t 'u'; $env:APPDATA = Join-Path $t 'r'; $env:LOCALAPPDATA = Join-Path $t 'l'
. (Join-Path (Split-Path $PSScriptRoot) 'claude-desktop-account.ps1')
$script:log = @(); $script:answers = @()
function Stop-App { $script:log += 'stop' }
function Start-App { $script:log += 'start' }
function Get-App { }
function Read-Host { $a, $script:answers = $script:answers; if ($null -eq $a) { throw 'unexpected prompt' }; if ($a -is [scriptblock]) { & $a } else { $a } }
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
    $signIn = { $script:out = -not (Test-Path (Join-Path $d 'config.json')); Login $d 'B' 'b0'; '' }
    $script:answers = @('12', 'bad name', '', '', $signIn, 'alt')
    Invoke-Main 'add' | Out-Null
    Check ($script:out) 'add opens the app signed out, and waits until signed in'
    Check ((Cookie (Join-Path $Accounts 'alt')) -eq 'b0' -and (Cookie $d) -eq 'b0') 'add saved the second login too'
    Check ((Cookie (Join-Path $Accounts 'main+1@x.com')) -eq 'a1') 'add saved the first login, rejecting bad names'
    Check (($script:log -join ',') -eq 'stop,start,stop,start') 'app closed before and reopened after'

    Login $d 'B' 'b1'
    Invoke-Main 'main' | Out-Null
    Check ((Cookie $d) -eq 'a1' -and (Get-AccountId $d) -eq 'A') 'switch restores main'
    Check ((Cookie (Join-Path $Accounts 'alt')) -eq 'b1') 'second login was re-saved'
    Invoke-Main 'undo' | Out-Null
    Check ((Cookie $d) -eq 'b1') 'undo puts the previous login back'
    Invoke-Main 'undo' | Out-Null
    Check ((Cookie $d) -eq 'a1') 'undo again returns to where it was'
    $script:answers = @('undo'); Invoke-Main 'add' | Out-Null
    Check ((Cookie $d) -eq 'a1' -and (Get-AccountId $d) -eq 'A') 'changing your mind during add'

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

    # terminal logins
    $cl = Join-Path $env:USERPROFILE '.claude'
    function Term($file, $tok, $mail) { Set-Content $file "{`"claudeAiOauth`":{`"accessToken`":`"a-$tok`",`"refreshToken`":`"r-$tok`",`"scopes`":[`"one`"],`"expiresAt`":1767139200000},`"oauthAccount`":{`"emailAddress`":`"$mail`"},`"mcpOAuth`":{`"x`":1}}" }
    function Invoke-RestMethod { throw 'offline' }
    function Select-File { $script:pick }
    $script:pick = ''; Invoke-Main 'import' | Out-Null
    Check $true 'closing the picker does nothing'
    $bad = Join-Path $t 'bad.json'; Set-Content $bad '{"hello":1}'; $script:pick = $bad
    Check (Throws { Invoke-Main 'import' }) 'a file that is not a login is refused'
    Set-Content $bad 'not json'
    Check (Throws { Invoke-Main 'import' }) 'a broken file is refused'
    Term $TermLive 'old' ''
    Set-Content $TermConf '{"projects":{"C:/x":{},"c:/x":{}},"oauthAccount":{"accountUuid":"Z","emailAddress":"zed@x.com"},"n":"$1"}'
    $script:pick = Join-Path $t 'download.json'; Term $script:pick 'new' 'pal@x.com'
    Remove-Item (Join-Path $Accounts 'main+1@x.com.json'); $script:answers = @('y')
    Invoke-Main 'import' | Out-Null
    $slot = Read-Json (Join-Path $Accounts 'pal@x.com.json')
    Check ($slot.claudeAiOauth.refreshToken -eq 'r-new' -and -not $slot.mcpOAuth) 'import adds the login to the accounts folder, and only the login'
    $lv = Read-Json $TermLive
    Check ($lv.claudeAiOauth.refreshToken -eq 'r-new' -and $lv.mcpOAuth.x -eq 1 -and $lv.claudeAiOauth.scopes -is [array]) 'terminal switched, MCP logins kept'
    $conf = Get-Content $TermConf -Raw
    Check ($conf -match 'pal@x.com' -and $conf -notmatch 'zed@' -and $conf.Contains('"C:/x":{},"c:/x":{}') -and $conf.Contains('"n":"$1"')) 'only the account part of .claude.json changed'
    Check ((Read-Json (Join-Path $Accounts 'zed@x.com.json')).claudeAiOauth.refreshToken -eq 'r-old') 'replaced terminal login was saved'
    Invoke-Main 't2' | Out-Null
    Check ((Read-Json $TermLive).claudeAiOauth.refreshToken -eq 'r-old') 'switch back with t2'
    Term $script:pick 'other' 'pal@x.com'; $script:answers = @('n')
    Invoke-Main 'import' | Out-Null
    Check ((Read-Json (Join-Path $Accounts 'pal@x.com.json')).claudeAiOauth.refreshToken -eq 'r-new') 'replacing a saved login asks first'
    Invoke-Main 't1' | Out-Null; $script:answers = @('y', 'y'); Invoke-Main 'import' | Out-Null
    Check ((Read-Json $TermLive).claudeAiOauth.refreshToken -eq 'r-other' -and (Read-Json (Join-Path $Accounts 'pal@x.com.json')).claudeAiOauth.refreshToken -eq 'r-other') 'a picked file replaces the live login of the same account'
    Check (Throws { Invoke-Main 't9' }) 'unknown terminal number refused'
    Check (@(Get-Saved).Count -eq 2) 'desktop accounts unaffected'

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
