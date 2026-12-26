param(
    [Parameter(Mandatory = $true)]
    [string]$Version,

    [string]$Notes = "Bug fixes and improvements.",
    [string]$Repo = "Mohamed-Afifi545/scentora",
    [switch]$SkipWebBuild,
    [switch]$SkipGitPush
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ProjectRoot

$CleanVersion = $Version.Trim().TrimStart('v', 'V')
$Tag = "v$CleanVersion"

Write-Host "`n=== Scentora Release Publisher ($Tag) ===" -ForegroundColor Cyan

# 1. Configure Java + Android + Flutter toolchain
$jdk = Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
if ($jdk) { $env:JAVA_HOME = $jdk.FullName }
if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk" }
$env:PATH = "C:\src\flutter\bin;$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:PATH"

# Locate gh CLI (Antigravity GitHub plugin launcher first, fallback to system gh)
$PluginGh = "$env:USERPROFILE\.gemini\config\plugins\github\skills\github\scripts\gh.cmd"
if (Test-Path $PluginGh) {
    $GhExe = $PluginGh
} else {
    $GhExe = "gh"
}

# 2. Bump version in pubspec.yaml (auto-increment build number) & UpdateService.fallbackVersion
$pubspecPath = Join-Path $ProjectRoot "pubspec.yaml"
$pubspec = Get-Content $pubspecPath -Raw
if ($pubspec -match 'version:\s*[\d\.]+\+(\d+)') {
    $nextBuild = ([int]$Matches[1]) + 1
} else {
    $nextBuild = 2
}
$pubspecUpdated = [regex]::Replace($pubspec, 'version:\s*[^\r\n]+', "version: $CleanVersion+$nextBuild", 1)
Set-Content -Path $pubspecPath -Value $pubspecUpdated -NoNewline

$updateSvcPath = Join-Path $ProjectRoot "lib\services\update_service.dart"
$updateSvc = Get-Content $updateSvcPath -Raw
$updateSvcUpdated = [regex]::Replace($updateSvc, "fallbackVersion\s*=\s*'[^']+'", "fallbackVersion = '$CleanVersion'", 1)
Set-Content -Path $updateSvcPath -Value $updateSvcUpdated -NoNewline
Write-Host "[1/5] Bumped version to $CleanVersion+$nextBuild" -ForegroundColor Green

# 3. Run unit tests
Write-Host "[2/5] Running Flutter tests..." -ForegroundColor Yellow
flutter test
if ($LASTEXITCODE -ne 0) { throw "flutter test failed!" }

# 4. Build signed compact release APK (and optional web preview)
if (-not $SkipWebBuild) {
    Write-Host "[3/5] Building Flutter Web preview..." -ForegroundColor Yellow
    flutter build web --release --base-href /app/
    if ($LASTEXITCODE -ne 0) { throw "flutter build web failed!" }
}

Write-Host "[4/5] Building signed release APK (arm64-v8a)..." -ForegroundColor Yellow
flutter build apk --release --split-per-abi
if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed!" }

$builtApk = Join-Path $ProjectRoot "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
$targetApk = Join-Path $ProjectRoot "Scentora.apk"
Copy-Item -Path $builtApk -Destination $targetApk -Force
$sizeMb = [math]::Round((Get-Item $targetApk).Length / 1MB, 2)
Write-Host "Built Scentora.apk ($sizeMb MB)" -ForegroundColor Green

# 5. Commit, push & publish GitHub Release with Scentora.apk attached
if (-not $SkipGitPush) {
    git add -A
    $staged = git diff --cached --name-only
    if ($staged) {
        git commit -m "Release $Tag"
    }
    git push origin main
    if ($LASTEXITCODE -ne 0) { throw "git push failed!" }
}

Write-Host "[5/5] Publishing GitHub Release $Tag with Scentora.apk..." -ForegroundColor Yellow
& $GhExe release create $Tag $targetApk --repo $Repo --title "Scentora $Tag" --notes $Notes
if ($LASTEXITCODE -ne 0) { throw "gh release create failed!" }

Write-Host "`nDone! Installed Scentora apps will now notify and update to $Tag automatically." -ForegroundColor Cyan
