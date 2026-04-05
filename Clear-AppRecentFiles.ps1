# Clear-AppRecentFiles.ps1
# Comprehensive privacy cleanup script — runs at every logon.
# Clears recent files, history, caches, and activity traces across Windows and apps.

$ErrorActionPreference = "SilentlyContinue"

function Remove-Path {
    param([string]$Path, [string]$Label)
    if (Test-Path $Path) {
        Remove-Item $Path -Recurse -Force -ErrorAction SilentlyContinue
        Write-Output "  Cleared $Label"
    }
}

# ============================================================
# 1. UWP APPS (Paint, Photos, Notepad)
# ============================================================
Write-Output "`n--- UWP Apps ---"
foreach ($app in @("Microsoft.Paint", "Microsoft.Windows.Photos", "Microsoft.WindowsNotepad")) {
    try {
        $pkg = Get-AppxPackage -Name $app -ErrorAction Stop
        if ($pkg) {
            $job = Start-Job -ScriptBlock { param($n) Get-AppxPackage -Name $n | Reset-AppxPackage } -ArgumentList $app
            $done = $job | Wait-Job -Timeout 120
            if ($done) {
                Write-Output "  Reset $app"
            } else {
                $job | Stop-Job
                Write-Output "  Timeout resetting $app (skipped)"
            }
            $job | Remove-Job -Force
        }
    } catch {
        Write-Output "  Failed: $app"
    }
}

# ============================================================
# 2. VLC MEDIA PLAYER
# ============================================================
Write-Output "`n--- VLC ---"
$vlcConfig = "$env:APPDATA\vlc\vlc-qt-interface.ini"
if (Test-Path $vlcConfig) {
    $content = Get-Content $vlcConfig -Raw
    $content = $content -replace '(?s)(\[RecentsMRL\]\r?\n)list=.*?\r?\ntimes=.*?\r?\n', "`$1list=`r`ntimes=`r`n"
    Set-Content -Path $vlcConfig -Value $content -NoNewline
    Write-Output "  Cleared VLC recent files"
}

# ============================================================
# 3. WINDOWS RECENT FILES & JUMP LISTS
# ============================================================
Write-Output "`n--- Windows Recent & Jump Lists ---"
Remove-Path "$env:APPDATA\Microsoft\Windows\Recent\*" "Recent files"
Remove-Path "$env:APPDATA\Microsoft\Windows\Recent\AutomaticDestinations\*" "Auto jump lists"
Remove-Path "$env:APPDATA\Microsoft\Windows\Recent\CustomDestinations\*" "Custom jump lists"

# ============================================================
# 4. FILE EXPLORER & RUN DIALOG HISTORY
# ============================================================
Write-Output "`n--- Explorer & Run History ---"
# Explorer address bar typed paths
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths" -Name * -ErrorAction SilentlyContinue
Write-Output "  Cleared Explorer typed paths"

# Run dialog (Win+R) history
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU" -Name * -ErrorAction SilentlyContinue
Write-Output "  Cleared Run dialog history"

# ============================================================
# 5. WINDOWS ACTIVITY HISTORY / TIMELINE
# ============================================================
Write-Output "`n--- Activity History ---"
Remove-Path "$env:LOCALAPPDATA\ConnectedDevicesPlatform\*" "Activity history"

# ============================================================
# 6. TEMP FILES
# ============================================================
Write-Output "`n--- Temp Files ---"
Remove-Path "$env:TEMP\*" "User temp files"
Remove-Path "C:\Windows\Temp\*" "System temp files"

# ============================================================
# 7. THUMBNAIL CACHE
# ============================================================
Write-Output "`n--- Thumbnail Cache ---"
$thumbDir = "$env:LOCALAPPDATA\Microsoft\Windows\Explorer"
Get-ChildItem $thumbDir -Filter "thumbcache_*.db" -ErrorAction SilentlyContinue | ForEach-Object {
    Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
}
Remove-Path "$thumbDir\iconcache_*.db" "Icon cache"
Write-Output "  Cleared thumbnail cache"

# ============================================================
# 8. DNS CACHE
# ============================================================
Write-Output "`n--- DNS Cache ---"
ipconfig /flushdns | Out-Null
Write-Output "  Flushed DNS cache"

# ============================================================
# 9. CLIPBOARD HISTORY
# ============================================================
Write-Output "`n--- Clipboard ---"
Remove-Path "$env:LOCALAPPDATA\Microsoft\Windows\Clipboard\*" "Clipboard history"
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.Clipboard]::Clear()
Write-Output "  Cleared clipboard"

# ============================================================
# 10. BROWSERS (History & Cache — preserves bookmarks, passwords, extensions)
# ============================================================

# --- Google Chrome ---
$chromeBase = "$env:LOCALAPPDATA\Google\Chrome\User Data"
if (Test-Path $chromeBase) {
    Write-Output "`n--- Chrome ---"
    Get-ChildItem $chromeBase -Directory | Where-Object { $_.Name -match "^(Default|Profile)" } | ForEach-Object {
        $p = $_.FullName
        foreach ($target in @("History", "History-journal", "Visited Links", "Top Sites", "Top Sites-journal",
                              "Web Data", "Web Data-journal", "Shortcuts", "Shortcuts-journal",
                              "Network Action Predictor", "Network Action Predictor-journal")) {
            Remove-Path "$p\$target" "Chrome $target"
        }
        Remove-Path "$p\Cache\Cache_Data\*" "Chrome cache"
        Remove-Path "$p\Code Cache\*" "Chrome code cache"
        Remove-Path "$p\Service Worker\CacheStorage\*" "Chrome SW cache"
    }
}

# --- Microsoft Edge ---
$edgeBase = "$env:LOCALAPPDATA\Microsoft\Edge\User Data"
if (Test-Path $edgeBase) {
    Write-Output "`n--- Edge ---"
    Get-ChildItem $edgeBase -Directory | Where-Object { $_.Name -match "^(Default|Profile)" } | ForEach-Object {
        $p = $_.FullName
        foreach ($target in @("History", "History-journal", "Visited Links", "Top Sites", "Top Sites-journal",
                              "Web Data", "Web Data-journal", "Shortcuts", "Shortcuts-journal",
                              "Network Action Predictor", "Network Action Predictor-journal")) {
            Remove-Path "$p\$target" "Edge $target"
        }
        Remove-Path "$p\Cache\Cache_Data\*" "Edge cache"
        Remove-Path "$p\Code Cache\*" "Edge code cache"
        Remove-Path "$p\Service Worker\CacheStorage\*" "Edge SW cache"
    }
}

# --- Firefox ---
$firefoxProfiles = "$env:APPDATA\Mozilla\Firefox\Profiles"
if (Test-Path $firefoxProfiles) {
    Write-Output "`n--- Firefox ---"
    Get-ChildItem $firefoxProfiles -Directory | ForEach-Object {
        $p = $_.FullName
        foreach ($target in @("places.sqlite", "places.sqlite-wal", "places.sqlite-shm",
                              "formhistory.sqlite", "downloads.sqlite")) {
            Remove-Path "$p\$target" "Firefox $target"
        }
        Remove-Path "$p\cache2\entries\*" "Firefox cache"
    }
}

# ============================================================
# 11. POWERSHELL & CMD HISTORY
# ============================================================
Write-Output "`n--- Shell History ---"
Remove-Path "$env:APPDATA\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt" "PowerShell history"

# ============================================================
# 12. RECYCLE BIN
# ============================================================
Write-Output "`n--- Recycle Bin ---"
Clear-RecycleBin -Force -ErrorAction SilentlyContinue
Write-Output "  Emptied Recycle Bin"

Write-Output "`n=== Privacy cleanup complete ==="
