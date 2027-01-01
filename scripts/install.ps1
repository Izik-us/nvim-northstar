# Install Northstar into %LOCALAPPDATA%\nvim, backing up what is there.
$ErrorActionPreference = 'Stop'
$src = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$dest = Join-Path $env:LOCALAPPDATA 'nvim'

foreach ($tool in 'git', 'nvim') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool is required on PATH" }
}
nvim --headless -u NONE -c 'lua os.exit(vim.fn.has("nvim-0.13") == 1 and 0 or 1)' -c 'q'
if ($LASTEXITCODE -ne 0) { throw 'Neovim 0.13 or newer is required' }

if ($src -ne $dest) {
    if (Test-Path $dest) {
        $backup = "$dest.backup.$(Get-Date -Format yyyyMMddHHmmss)"
        Move-Item $dest $backup
        Write-Host "Existing configuration moved to $backup"
    }
    Copy-Item $src $dest -Recurse
}
nvim --headless '+Lazy! restore' +qa
Write-Host 'Done. Start nvim, then run :checkhealth northstar.core'
