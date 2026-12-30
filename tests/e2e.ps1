# Full run on a throwaway Windows machine (CI only): real installer, processes and file
# locks, with a fake claude.exe. Refuses to run where Claude's data already exists.
$ErrorActionPreference = 'Stop'
if (-not $env:CI) { throw 'CI only: this writes to the real Claude data folder.' }
$d = Join-Path $env:APPDATA 'Claude'
if (Test-Path $d) { throw 'Claude data already exists here.' }
$root = Split-Path $PSScriptRoot
$ps1 = Join-Path $env:USERPROFILE '.claude-desktop-accounts\claude-desktop-account.ps1'
$accounts = Join-Path $env:USERPROFILE '.claude\accounts'
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude accounts.lnk'
$appDir = Join-Path $env:LOCALAPPDATA 'AnthropicClaude'
function Check($ok, $what) { if (-not $ok) { throw "FAIL: $what" }; "ok $what" }
function Login($dir, $id, $tok) {
    [void](New-Item -ItemType Directory -Force (Join-Path $dir 'Network'))
    Set-Content (Join-Path $dir 'config.json') "{`"lastKnownAccountUuid`":`"$id`",`"oauth:tokenCacheV2`":`"$tok`"}"
    Set-Content (Join-Path $dir 'Network\Cookies') $tok
}
function LiveId { try { (Get-Content (Join-Path $d 'config.json') -Raw | ConvertFrom-Json).lastKnownAccountUuid } catch { '' } }
function App { @(Get-Process claude -ErrorAction SilentlyContinue) }
function Until($sb) { for ($i = 0; $i -lt 60; $i++) { if (& $sb) { return $true }; Start-Sleep -Milliseconds 500 }; $false }
function Run { powershell.exe -NoProfile -ExecutionPolicy Bypass -File $ps1 @args }

$old = Join-Path $env:USERPROFILE '.claude-desktop-accounts\accounts\main'
Login $old 'A' 'a0'
& (Join-Path $root 'install.ps1')
Check ((Test-Path (Join-Path $accounts 'main\config.json')) -and -not (Test-Path $old)) 'logins from the first version moved'
Check ((Test-Path $ps1) -and (Test-Path $lnk)) 'installed'
Check (Test-Path (Join-Path $env:USERPROFILE '.claude\skills\desktop-account\SKILL.md')) 'skill installed'

# A windowless app that locks the cookie file like the real one does.
[void](New-Item -ItemType Directory -Force $appDir)
$src = 'using System;using System.IO;class P{static void Main(){using(File.Open(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),"Claude\\Network\\Cookies"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None))System.Threading.Thread.Sleep(600000);}}'
$cs = Join-Path $env:TEMP 'fake.cs'; Set-Content $cs $src
& (Join-Path $env:SystemRoot 'Microsoft.NET\Framework64\v4.0.30319\csc.exe') /nologo "/out:$appDir\claude.exe" $cs
Check (Test-Path "$appDir\claude.exe") 'fake app built'

Login $d 'A' 'a1'; Set-Content (Join-Path $d 'Local State') 'key'
Login (Join-Path $accounts 'alt') 'B' 'b1'
Start-Process "$appDir\claude.exe"; Check (Until { App }) 'fake app running'
$first = (App)[0].Id

$list = (Run list 6>&1 | Out-String)
Check ($list -match '1\. alt' -and $list -match '2\. main\s+\(current\)') 'list'

Add-Type -AssemblyName System.Windows.Forms
[void](New-Object System.Windows.Forms.OpenFileDialog)
Check $true 'file picker is available'
$login = '{"claudeAiOauth":{"accessToken":"a","refreshToken":"%"},"oauthAccount":{"emailAddress":"#@x.com"}}'
Set-Content (Join-Path $accounts 'one@x.com.json') $login.Replace('%', 'r1').Replace('#', 'one')
Set-Content (Join-Path $accounts 'two@x.com.json') $login.Replace('%', 'r2').Replace('#', 'two')
Copy-Item (Join-Path $accounts 'one@x.com.json') (Join-Path $env:USERPROFILE '.claude\.credentials.json')
Run t2
$raw = [IO.File]::ReadAllBytes((Join-Path $env:USERPROFILE '.claude\.credentials.json'))
Check ($raw[0] -eq 123 -and [Text.Encoding]::UTF8.GetString($raw) -match '"r2"') 'terminal login switched, no BOM'
Remove-Item (Join-Path $accounts '*.json'), (Join-Path $accounts '*.bak')

Run alt
Check ((LiveId) -eq 'B') 'switched while the app was open'
Check ((Get-Content (Join-Path $accounts 'main\Network\Cookies')) -eq 'a1') 'refreshed login saved'
Check ((Until { App }) -and (App)[0].Id -ne $first) 'app was closed and reopened'

Run main -Detach
Check (Until { (LiveId) -eq 'A' }) 'detached switch (what /desktop-account uses)'
Check (Until { App }) 'app reopened'

Check (Test-Path (Join-Path (Split-Path $ps1) 'uninstall.ps1')) 'uninstaller installed'
'n' | powershell.exe -NoProfile -ExecutionPolicy Bypass -File $ps1 uninstall
Check (-not (Test-Path $ps1) -and -not (Test-Path $lnk) -and (Test-Path (Join-Path $accounts 'main'))) 'uninstall keeps saved logins'
Set-Content (Join-Path $accounts 'x.json') 'terminal login'
function Read-Host { 'y' }
& (Join-Path $root 'uninstall.ps1')
Check (((Get-ChildItem $accounts | ForEach-Object Name) -join ',') -eq 'x.json' -and (LiveId) -eq 'A') 'full uninstall deletes only our logins'
App | Stop-Process -Force
