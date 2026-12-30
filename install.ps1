# Installs for the current user only: the script, the /desktop-account skill, a desktop shortcut.
$ErrorActionPreference = 'Stop'
$base  = Join-Path $env:USERPROFILE '.claude-desktop-accounts'
$skill = Join-Path $env:USERPROFILE '.claude\skills\desktop-account'
[void](New-Item -ItemType Directory -Force $base, $skill)
Copy-Item (Join-Path $PSScriptRoot 'claude-desktop-account.ps1'), (Join-Path $PSScriptRoot 'uninstall.ps1') $base -Force
Copy-Item (Join-Path $PSScriptRoot 'skill\SKILL.md') $skill -Force
# The first version kept saved logins in its own folder; bring them along.
$old = Join-Path $base 'accounts'
$accounts = Join-Path $env:USERPROFILE '.claude\accounts'
[void](New-Item -ItemType Directory -Force $accounts)
if (Test-Path $old) {
    Get-ChildItem $old -Directory | Where-Object { -not (Test-Path -LiteralPath (Join-Path $accounts $_.Name)) } |
        ForEach-Object { Move-Item -LiteralPath $_.FullName -Destination $accounts }
}
$ps1 = Join-Path $base 'claude-desktop-account.ps1'
Unblock-File $ps1, (Join-Path $base 'uninstall.ps1')
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude accounts.lnk'))
$lnk.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$ps1`""
$lnk.Save()
Write-Host 'Installed. Use the "Claude accounts" desktop shortcut, or type /desktop-account in the Code tab.'
