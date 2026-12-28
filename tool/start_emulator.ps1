# Starts the Android emulator, if none is running, and waits until it has booted.
# Run by the "Start emulator" task before a VS Code launch.

$emulatorId = 'Medium_Phone_API_37.0'
$timeoutSeconds = 180

$sdk = $env:ANDROID_HOME
if (-not $sdk) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\sdk' }
$adb = Join-Path $sdk 'platform-tools\adb.exe'
if (-not (Test-Path $adb)) {
    Write-Host "adb not found at $adb. Set ANDROID_HOME to the Android SDK folder."
    exit 1
}

function Get-EmulatorSerials {
    & $adb devices | ForEach-Object {
        if ($_ -match '^(emulator-\d+)\s+(\w+)') {
            [pscustomobject]@{ Serial = $Matches[1]; State = $Matches[2] }
        }
    }
}

function Test-Booted {
    foreach ($emulator in Get-EmulatorSerials) {
        if ($emulator.State -ne 'device') { continue }
        $booted = & $adb -s $emulator.Serial shell getprop sys.boot_completed
        if ("$booted".Trim() -eq '1') { return $true }
    }
    return $false
}

if (Test-Booted) { exit 0 }

# An emulator that is listed but not booted yet only needs waiting for.
if (-not (Get-EmulatorSerials)) {
    Write-Host "Starting emulator $emulatorId..."
    flutter emulators --launch $emulatorId
}

Write-Host 'Waiting for the emulator to boot...'
$deadline = (Get-Date).AddSeconds($timeoutSeconds)
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 2
    if (Test-Booted) {
        Write-Host 'Emulator ready.'
        exit 0
    }
}

Write-Host "The emulator did not boot within $timeoutSeconds seconds."
exit 1
