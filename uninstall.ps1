# Removes what install.ps1 added. Saved logins are only deleted if you say so.
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:USERPROFILE '.claude-desktop-accounts'
if (Test-Path (Join-Path $base 'switching.txt')) {
    throw 'A switch was interrupted. Open "Claude accounts" once so it can repair your login, then uninstall.'
}
$paths = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude accounts.lnk'),
    (Join-Path $env:USERPROFILE '.claude\skills\desktop-account'),
    (Join-Path $base 'claude-desktop-account.ps1'), (Join-Path $base 'uninstall.ps1')
foreach ($p in $paths) { if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force } }
# Only this tool's folders: the terminal version keeps <email>.json files in the same place.
$saved = @(Get-ChildItem (Join-Path $env:USERPROFILE '.claude\accounts') -Directory -ErrorAction SilentlyContinue |
    Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'config.json') })
if (((Test-Path $base) -or $saved) -and (Read-Host 'Also delete the saved logins? The account signed in now stays signed in. (y/N)') -eq 'y') {
    $saved | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
    if (Test-Path $base) { Remove-Item -LiteralPath $base -Recurse -Force }
}
Write-Host 'Uninstalled.'
if (Test-Path $base) { Write-Host 'Your saved logins were kept. Installing again picks them up.' }
