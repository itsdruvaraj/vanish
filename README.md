# 👻 Vanish

A Windows startup script that wipes recent file traces across apps, browsers, and system caches — for utmost privacy.

## What it clears

| Category | Details |
|---|---|
| **UWP Apps** | Paint, Photos, Notepad (full app reset) |
| **VLC** | Recent media list |
| **Windows** | Recent files, jump lists, Explorer & Run history, activity timeline |
| **Browsers** | Chrome & Edge history, cache, visited links (preserves bookmarks & passwords) |
| **System** | Temp files, thumbnail cache, DNS cache, clipboard history |
| **Shell** | PowerShell command history |
| **Recycle Bin** | Auto-emptied |

## Setup

### 1. Install the script

Copy `Clear-AppRecentFiles.ps1` to your preferred location (e.g. `~\Scripts\`).

### 2. Register the startup task

```powershell
$action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$env:USERPROFILE\Scripts\Clear-AppRecentFiles.ps1`""

$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME

$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable

Register-ScheduledTask `
    -TaskName "ClearAppRecentFiles" `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Description "Vanish — clears recent files and traces at every logon" `
    -Force
```

### 3. Run manually (anytime)

```powershell
.\Clear-AppRecentFiles.ps1
```

## Manage

```powershell
# Disable
Disable-ScheduledTask -TaskName "ClearAppRecentFiles"

# Re-enable
Enable-ScheduledTask -TaskName "ClearAppRecentFiles"

# Remove entirely
Unregister-ScheduledTask -TaskName "ClearAppRecentFiles"
```

## Notes

- UWP app resets clear **all** app data (settings + recent files), not just recent files.
- Browser bookmarks, saved passwords, and extensions are **preserved**.
- Firefox support is included but only activates if Firefox is installed.
- The script skips items that don't exist on your system.
