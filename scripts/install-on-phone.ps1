param(
    [string]$DeviceId = "001216495001049",
    [string]$ApkPath = ""
)

$ErrorActionPreference = "Stop"

$PackageName = "com.unipulse.campus"
$ArtifactName = "unipulse-debug-apk"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$DownloadDir = Join-Path $RepoRoot ".tmp-apk"

function Resolve-Adb {
    $cmd = Get-Command "adb" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $sdkAdb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
    if (Test-Path $sdkAdb) { return $sdkAdb }

    throw "adb.exe not found on PATH or at $sdkAdb"
}

$Adb = Resolve-Adb
Write-Host "Using ADB: $Adb" -ForegroundColor Cyan

# 1. Verify connected device & configure reverse port forwarding for local Wrangler API (8787)
$devices = & $Adb devices
if ($devices -notmatch $DeviceId) {
    throw "Android device $DeviceId is not connected via USB debugging. Output:`n$devices"
}

Write-Host "Forwarding tcp:8787 -> tcp:8787 on device $DeviceId..." -ForegroundColor Cyan
& $Adb -s $DeviceId reverse tcp:8787 tcp:8787

# 2. Locate local APK or download latest GitHub Actions artifact via gh CLI
$CandidatePaths = @(
    $ApkPath,
    (Join-Path $RepoRoot "apps\mobile\build\app\outputs\flutter-apk\app-debug.apk"),
    (Join-Path $RepoRoot "app-debug.apk"),
    (Join-Path $DownloadDir "app-debug.apk")
) | Where-Object { $_ -and $_.Trim() -ne "" }

$ResolvedApk = $CandidatePaths | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $ResolvedApk) {
    $gh = Get-Command "gh" -ErrorAction SilentlyContinue
    if ($gh) {
        Write-Host "Local app-debug.apk not found. Downloading latest '$ArtifactName' artifact via GitHub CLI..." -ForegroundColor Yellow
        if (-not (Test-Path $DownloadDir)) {
            New-Item -ItemType Directory -Path $DownloadDir | Out-Null
        }
        Push-Location $RepoRoot
        try {
            & $gh.Source run download --name $ArtifactName --dir $DownloadDir
        } finally {
            Pop-Location
        }
        $found = Get-ChildItem -Path $DownloadDir -Filter "app-debug.apk" -Recurse | Select-Object -First 1
        if ($found) {
            $ResolvedApk = $found.FullName
        }
    }
}

if (-not $ResolvedApk) {
    throw "Could not find app-debug.apk locally or download '$ArtifactName' via gh CLI. Download the artifact from GitHub Actions and pass -ApkPath <path-to-app-debug.apk>."
}

Write-Host "Installing APK: $ResolvedApk" -ForegroundColor Green
& $Adb -s $DeviceId install -r $ResolvedApk
if ($LASTEXITCODE -ne 0) {
    throw "adb install failed with exit code $LASTEXITCODE"
}

# 3. Launch UniPulse MainActivity
Write-Host "Launching $PackageName/.MainActivity on $DeviceId..." -ForegroundColor Green
& $Adb -s $DeviceId shell am start -n "$PackageName/.MainActivity"

# 4. Stream live Flutter logs
Write-Host "Streaming live Flutter logs (Ctrl+C to stop)..." -ForegroundColor Cyan
& $Adb -s $DeviceId logcat -s flutter
