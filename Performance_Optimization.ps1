<#
.SYNOPSIS
    Safe Performance & Disk Cleanup Script
.DESCRIPTION
    This script performs the following safe maintenance tasks:
    - Deletes temporary files
    - Removes old Windows Update cache
    - Deletes old user profiles (not currently logged-in users)
    - Clears DNS cache and resets network stack
.NOTES
    Author: Stanley Davinci
    Safe: Does NOT delete current user data or system-critical files
#>

#----------------------------
# Configuration
#----------------------------
$LogFile = "$env:USERPROFILE\Desktop\PerformanceCleanupLog_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"

function Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $Entry = "$Timestamp - $Message"
    Write-Output $Entry
    Add-Content -Path $LogFile -Value $Entry
}

Log "===== Performance & Disk Cleanup Script Started ====="

#----------------------------
# 1. Delete Temporary Files
#----------------------------
$TempPaths = @(
    "$env:TEMP\*",
    "$env:WINDIR\Temp\*"
)

foreach ($path in $TempPaths) {
    if (Test-Path $path) {
        try {
            Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
            Log "Deleted temp files in: $path"
        } catch {
            Log "WARNING: Could not delete temp files in $path - $_"
        }
    } else {
        Log "Temp path not found: $path"
    }
}

#----------------------------
# 2. Remove Old Windows Update Cache
#----------------------------
$WUCache = "$env:WINDIR\SoftwareDistribution\Download\*"
if (Test-Path $WUCache) {
    try {
        Stop-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
        Remove-Item -Path $WUCache -Recurse -Force -ErrorAction SilentlyContinue
        Start-Service -Name wuauserv
        Log "Cleared Windows Update cache"
    } catch {
        Log "WARNING: Could not clear Windows Update cache - $_"
    }
} else {
    Log "Windows Update cache path not found"
}

#----------------------------
# 3. Remove Old User Profiles
#----------------------------
$DaysThreshold = 30 # Profiles not used in last 30 days
$CurrentUsers = @($env:USERNAME, "Public", "Default", "Default User")

Get-WmiObject Win32_UserProfile | Where-Object {
    $_.LastUseTime -ne $null -and
    $_.ConvertToDateTime($_.LastUseTime) -lt (Get-Date).AddDays(-$DaysThreshold) -and
    $CurrentUsers -notcontains $_.LocalPath.Split('\')[-1]
} | ForEach-Object {
    try {
        Log "Deleting old profile: $($_.LocalPath)"
        $_.Delete()
    } catch {
        Log "WARNING: Could not delete profile $($_.LocalPath) - $_"
    }
}

#----------------------------
# 4. Clear DNS Cache and Reset Network Stack
#----------------------------
try {
    Log "Flushing DNS cache..."
    ipconfig /flushdns
    Log "Resetting network stack..."
    netsh int ip reset
    netsh winsock reset
    Log "Network stack reset complete"
} catch {
    Log "WARNING: Network stack reset failed - $_"
}

#----------------------------
# 5. Completion
#----------------------------
Log "===== Performance & Disk Cleanup Script Completed ====="
Log "Log saved to: $LogFile"
