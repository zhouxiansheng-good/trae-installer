# Trae IDE + Trae Work One-Click Install Script
# Run: irm https://raw.githubusercontent.com/zhouxiansheng-good/trae-installer/main/trae-auto-setup.ps1 | iex
# Or:  powershell -ExecutionPolicy Bypass -File trae-auto-setup.ps1

$ErrorActionPreference = "Stop"

function Write-Section($text) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  $text" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
}

function Wait-Download($filter, $excludeFilter, $timeoutSec = 300) {
    $waited = 0
    while ($waited -lt $timeoutSec) {
        $found = Get-ChildItem -Path "$env:USERPROFILE\Downloads" -Filter $filter -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notlike $excludeFilter } |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($found -and -not $found.Name.EndsWith(".crdownload") -and -not $found.Name.EndsWith(".tmp")) {
            $s1 = $found.Length
            Start-Sleep 3
            $s2 = (Get-Item $found.FullName).Length
            if ($s1 -eq $s2) { return $found }
        }
        Start-Sleep 2
        $waited += 2
        if ($waited % 10 -eq 0) { Write-Host "  Waiting... ($waited s)" }
    }
    return $null
}

Write-Section "Trae IDE + Trae Work One-Click Install"

# Step 0: Environment Check
Write-Host "`n[Step 0] Environment Check..." -ForegroundColor Yellow
$osInfo = Get-CimInstance Win32_OperatingSystem
Write-Host "  OS: $($osInfo.Caption) ($($osInfo.OSArchitecture))"

$installPath = "D:\Trae"
$workPath = "D:\Trae Work"
if (-not (Test-Path "D:\")) {
    Write-Host "  D drive not found, fallback to C drive" -ForegroundColor Yellow
    $installPath = "C:\Program Files\Trae"
    $workPath = "C:\Program Files\Trae Work"
} else {
    $dFree = [math]::Round((Get-PSDrive D).Free / 1GB, 2)
    Write-Host "  D drive free: ${dFree} GB"
}
Write-Host "  Install target: $installPath"

# Check Node.js
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if ($nodeCmd) {
    Write-Host "  Node.js: $(& node --version) (OK)" -ForegroundColor Green
} else {
    Write-Host "  Node.js: NOT FOUND, installing..." -ForegroundColor Red
    $nodeUrl = "https://nodejs.org/dist/v22.16.0/node-v22.16.0-x64.msi"
    $nodeMsi = "$env:TEMP\node-install.msi"
    $ProgressPreference = "SilentlyContinue"
    Invoke-WebRequest -Uri $nodeUrl -OutFile $nodeMsi -UseBasicParsing
    Start-Process msiexec.exe -ArgumentList "/i", $nodeMsi, "/quiet", "/norestart" -Wait
    Remove-Item $nodeMsi -ErrorAction SilentlyContinue
    $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH","User")
    if (Get-Command node -ErrorAction SilentlyContinue) {
        Write-Host "  Node.js installed: $(& node --version)" -ForegroundColor Green
    } else {
        Write-Host "  Node.js install FAILED. Install manually from nodejs.org" -ForegroundColor Red
    }
}

# Step 1: Download Trae IDE
Write-Host "`n[Step 1] Download Trae IDE..." -ForegroundColor Yellow
Write-Host "  Opening download page in browser..." -ForegroundColor Cyan
Write-Host "  >>> Please click the Windows download button in the browser <<<" -ForegroundColor Yellow
Start-Process "https://www.trae.cn/ide/download"

Write-Host "  Waiting for download to complete..." -ForegroundColor Cyan
$installer = Wait-Download -filter "Trae*Setup*.exe" -excludeFilter "*SOLO*" -timeoutSec 300

if ($installer) {
    $sizeMB = [math]::Round($installer.Length / 1MB, 2)
    Write-Host "  Found: $($installer.Name) (${sizeMB} MB)" -ForegroundColor Green
} else {
    Write-Host "  Auto-detect timeout. Please enter installer file path:" -ForegroundColor Yellow
    Write-Host "  (e.g. C:\Users\$env:USERNAME\Downloads\Trae-CN-Setup-x64.exe)" -ForegroundColor Cyan
    $mp = Read-Host
    if ($mp -and (Test-Path $mp)) { $installer = Get-Item $mp }
    elseif ($mp) {
        $tp = Join-Path "$env:USERPROFILE\Downloads" $mp
        if (Test-Path $tp) { $installer = Get-Item $tp }
    }
}

# Step 2: Install Trae IDE
if ($installer) {
    Write-Host "`n[Step 2] Install Trae IDE to $installPath ..." -ForegroundColor Yellow
    try {
        Start-Process -FilePath $installer.FullName -ArgumentList "/S", "/D=$installPath" -Wait
        Write-Host "  Silent install done." -ForegroundColor Green
    } catch {
        Write-Host "  Silent failed, launching GUI installer..." -ForegroundColor Yellow
        Write-Host "  >>> Set install path to: $installPath <<<" -ForegroundColor Cyan
        Start-Process -FilePath $installer.FullName -Wait
    }
    if (Test-Path $installPath) {
        Write-Host "  Trae IDE installed at: $installPath" -ForegroundColor Green
    } else {
        Write-Host "  Check Start Menu for Trae IDE." -ForegroundColor Yellow
    }
} else {
    Write-Host "  No installer found. Skip Trae IDE install." -ForegroundColor Red
}

# Step 3: Download and Install Trae Work
Write-Host "`n[Step 3] Download Trae Work..." -ForegroundColor Yellow
Write-Host "  Opening download page in browser..." -ForegroundColor Cyan
Write-Host "  >>> Find and click 'Download SOLO' or 'Trae Work' button <<<" -ForegroundColor Yellow
Start-Process "https://www.trae.cn/ide/download#solo-download"

Write-Host "  Waiting for download to complete..." -ForegroundColor Cyan
$workInstaller = Wait-Download -filter "*SOLO*Setup*.exe" -excludeFilter "xxx" -timeoutSec 300
if (-not $workInstaller) {
    $workInstaller = Wait-Download -filter "*Trae*Work*Setup*.exe" -excludeFilter "xxx" -timeoutSec 60
}

if ($workInstaller) {
    $sizeMB = [math]::Round($workInstaller.Length / 1MB, 2)
    Write-Host "  Found: $($workInstaller.Name) (${sizeMB} MB)" -ForegroundColor Green
    Write-Host "  Installing to $workPath ..." -ForegroundColor Yellow
    try {
        Start-Process -FilePath $workInstaller.FullName -ArgumentList "/S", "/D=$workPath" -Wait
        Write-Host "  Trae Work install done." -ForegroundColor Green
    } catch {
        Write-Host "  Silent failed, launching GUI..." -ForegroundColor Yellow
        Start-Process -FilePath $workInstaller.FullName -Wait
    }
    if (Test-Path $workPath) {
        Write-Host "  Trae Work installed at: $workPath" -ForegroundColor Green
    } else {
        Write-Host "  Check Start Menu for Trae Work." -ForegroundColor Yellow
    }
} else {
    Write-Host "  Trae Work installer not found. Skip." -ForegroundColor Red
}

# Step 4: MCP Config
Write-Host "`n[Step 4] Configure MCP..." -ForegroundColor Yellow

$mcpJson = '{"mcpServers":{"context7":{"url":"https://mcp.context7.com/mcp"},"playwright":{"command":"cmd","args":["/c","npx","@playwright/mcp@latest"]},"filesystem":{"command":"cmd","args":["/c","npx","-y","@modelcontextprotocol/server-filesystem","D:\\Projects"]},"sequential-thinking":{"command":"cmd","args":["/c","npx","-y","@modelcontextprotocol/server-sequential-thinking"]},"fetch":{"command":"cmd","args":["/c","npx","-y","@modelcontextprotocol/server-fetch"]}}}'

$traeGlobalMcpDir = "$env:APPDATA\Trae\User\globalSettings"
if (Test-Path $traeGlobalMcpDir) {
    $mcpPath = Join-Path $traeGlobalMcpDir "mcp.json"
    $mcpJson | Out-File -FilePath $mcpPath -Encoding utf8 -Force
    Write-Host "  MCP config written to: $mcpPath" -ForegroundColor Green
} else {
    Write-Host "  Trae config dir not found yet (Trae IDE not launched)." -ForegroundColor Yellow
    Write-Host "  After launching Trae IDE, go to Settings > MCP > Add > Manual," -ForegroundColor Cyan
    Write-Host "  and paste this JSON:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host $mcpJson -ForegroundColor White
    Write-Host ""
    # Also save to Desktop for convenience
    $desktopMcp = "$env:USERPROFILE\Desktop\trae-mcp-config.json"
    $mcpJson | Out-File -FilePath $desktopMcp -Encoding utf8 -Force
    Write-Host "  Config also saved to: $desktopMcp" -ForegroundColor Green
}

# Step 5: Install Skills
Write-Host "`n[Step 5] Install Skills..." -ForegroundColor Yellow
if (Get-Command npx -ErrorAction SilentlyContinue) {
    Write-Host "  Installing find-skills..."
    & npx skills add https://github.com/vercel-labs/skills --skill find-skills --agent "trae-cn" 2>&1 | ForEach-Object { Write-Host "    $_" }
    Write-Host "  Installing frontend-design..."
    & npx skills add https://github.com/anthropics/skills --skill frontend-design --agent "trae-cn" 2>&1 | ForEach-Object { Write-Host "    $_" }
    Write-Host "  Skills done." -ForegroundColor Green
} else {
    Write-Host "  npx not available. After Trae IDE launch, run in its terminal:" -ForegroundColor Red
    Write-Host '  npx skills add https://github.com/vercel-labs/skills --skill find-skills --agent "trae-cn"'
}

# Done
Write-Section "Installation Complete!"
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Launch Trae IDE from Start Menu" -ForegroundColor White
Write-Host "  2. Complete first-run setup (theme, language)" -ForegroundColor White
Write-Host "  3. Login is optional - can skip" -ForegroundColor White
Write-Host "  4. Settings > MCP to verify MCP status (green = OK)" -ForegroundColor White
Write-Host "  5. Settings > Rules and Skills to verify skills" -ForegroundColor White
Write-Host ""
Write-Host "Press Enter to exit..."
Read-Host
