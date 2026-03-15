# Claude Switch — Windows PowerShell installer
# Run with: .\install.ps1

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host ""
Write-Host "Installing claude-switch..."

# Check for Node.js
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "Error: Node.js is required. Download from https://nodejs.org"
    exit 1
}

# Install globally from local directory
npm install -g $ScriptDir

Write-Host ""
Write-Host "✓ claude-switch installed!"
Write-Host ""
Write-Host "Get started:"
Write-Host "  claude-switch setup account1      # log in with your first account"
Write-Host "  claude-switch setup account2      # log in with your second account"
Write-Host "  claude-switch                     # launch Claude"
Write-Host "  claude-switch swap                # toggle accounts"
Write-Host "  claude-switch --help              # show all commands"
Write-Host ""
