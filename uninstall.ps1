# Removes what install.ps1 added. Saved logins are only deleted if you say so.
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:USERPROFILE '.claude-desktop-accounts'
if (Test-Path (Join-Path $base 'switching.txt')) {
    throw 'A switch was interrupted. Open "Claude accounts" once so it can repair your login, then uninstall.'
}
$paths = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude accounts.lnk'),
    (Join-Path $env:USERPROFILE '.claude\skills\desktop-account'),
    (Join-Path $base 'claude-desktop-account.ps1')
foreach ($p in $paths) { if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force } }
if ((Test-Path $base) -and (Read-Host 'Also delete the saved logins? The account signed in now stays signed in. (y/N)') -eq 'y') {
    Remove-Item -LiteralPath $base -Recurse -Force
}
Write-Host 'Uninstalled.'
