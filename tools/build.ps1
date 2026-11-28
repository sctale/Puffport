param(
    [int]$VersionCode = 1,
    [switch]$SkipGates,
    [switch]$SkipImport,
    [string]$PythonExe = ""
)

$ErrorActionPreference = "Stop"
$Repo = Split-Path -Parent $PSScriptRoot
$Proj = $Repo
$Godot = (Get-Command godot -ErrorAction SilentlyContinue).Source
if (-not $Godot) { throw "godot not found in PATH; install Godot 4.7.2 or add it to PATH" }
$AndroidSdk = $env:ANDROID_HOME
if (-not $AndroidSdk -or -not (Test-Path $AndroidSdk)) {
    $AndroidSdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
}
if (-not (Test-Path $AndroidSdk)) { throw "Android SDK not found; set ANDROID_HOME" }
$JavaHome = $env:JAVA_HOME
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\java.exe"))) {
    $adoptium = Get-ChildItem "C:\Program Files\Eclipse Adoptium" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "jdk-17*" } | Sort-Object Name -Descending | Select-Object -First 1
    if ($adoptium) { $JavaHome = $adoptium.FullName }
}
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\java.exe"))) { throw "JDK 17 not found; set JAVA_HOME" }
$BuildTools = Join-Path $AndroidSdk "build-tools\36.0.0"
if (-not (Test-Path (Join-Path $BuildTools "aapt2.exe"))) {
    $candidate = Get-ChildItem (Join-Path $AndroidSdk "build-tools") -Directory | Sort-Object Name -Descending | Select-Object -First 1
    if ($candidate) { $BuildTools = $candidate.FullName }
}
$env:JAVA_HOME = $JavaHome
$env:PATH = "$JavaHome\bin;$BuildTools;$env:PATH"

if ([string]::IsNullOrWhiteSpace($PythonExe)) {
    $candidatePython = Get-Command python -ErrorAction SilentlyContinue
    if ($candidatePython -and $candidatePython.Source -notmatch "Windows\\System32") {
        $PythonExe = $candidatePython.Source
    } elseif (Test-Path "C:\Program Files\Python313\python.exe") {
        $PythonExe = "C:\Program Files\Python313\python.exe"
    } else {
        $candidatePy = Get-Command py -ErrorAction SilentlyContinue
        if ($candidatePy) { $PythonExe = $candidatePy.Source }
    }
}
if ([string]::IsNullOrWhiteSpace($PythonExe) -or -not (Test-Path $PythonExe)) {
    throw "python not found; pass -PythonExe"
}
Write-Host "==> Python: $PythonExe" -ForegroundColor Cyan

function Read-Utf8([string]$path) {
    return [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
}

function Invoke-Godot([string[]]$arguments) {
    $old = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $out = & $Godot @arguments 2>&1 | Out-String
    $code = $LASTEXITCODE
    $ErrorActionPreference = $old
    Write-Host $out
    if ($code -ne 0) { throw "godot exited with $code" }
    return $out
}

$projectPath = Join-Path $Proj "project.godot"
if (-not (Test-Path $projectPath)) { throw "project.godot missing" }
$projectText = Read-Utf8 $projectPath
if ($projectText -notmatch 'config/version="([^"]+)"') { throw "cannot read config/version" }
$Version = $matches[1]

$propPath = Join-Path $Repo "keystore.properties"
if (-not (Test-Path $propPath)) { throw "keystore.properties missing" }
$props = @{}
foreach ($line in [System.IO.File]::ReadAllLines($propPath, [System.Text.Encoding]::UTF8)) {
    if ($line -match '^(.*?)=(.*)$') { $props[$matches[1].Trim()] = $matches[2].Trim() }
}
if (-not $props.ContainsKey("storePassword") -or -not $props.ContainsKey("keyAlias")) {
    throw "keystore.properties missing storePassword/keyAlias"
}
$keyAlias = $props["keyAlias"]
$storePwd = $props["storePassword"]
$keystoreFile = Join-Path $Repo "keystore\puffport-release.keystore"
if (-not (Test-Path $keystoreFile)) { throw "release keystore missing" }

Write-Host "==> Puffport $Version / versionCode $VersionCode" -ForegroundColor Cyan
Write-Host "==> generate export_presets.cfg" -ForegroundColor Cyan
$preset = @"
[preset.0]

name="Android"
platform="Android"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="build/*,.godot/*,tests/*,tools/*,specs/*,docs/*,reference/*,keystore/*,*.apk"
export_path="build/android/Puffport.apk"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
gradle_build/use_gradle_build=false
gradle_build/export_format=0
gradle_build/min_sdk=""
gradle_build/target_sdk=""
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=$VersionCode
version/name="$Version"
package/unique_name="com.sctale.puffport"
package/name="泡泡港回收队"
package/signed=true
package/app_category=2
package/retain_data_on_uninstall=false
package/exclude_from_recents=false
package/show_in_android_tv=false
package/show_in_app_library=true
package/show_as_launcher_app=false
launcher_icons/main_192x192="res://assets/icons/app_icon_192.png"
launcher_icons/adaptive_foreground_432x432="res://assets/icons/app_icon_foreground.png"
launcher_icons/adaptive_background_432x432="res://assets/icons/app_icon_background.png"
launcher_icons/adaptive_monochrome_432x432="res://assets/icons/app_icon_monochrome.png"
graphics/opengl_debug=false
xr_features/xr_mode=0
screen/immersive_mode=true
screen/support_small=true
screen/support_normal=true
screen/support_large=true
screen/support_xlarge=true
user_data_backup/allow=false
command_line/extra_args=""
apk_expansion/enable=false
apk_expansion/SALT=""
apk_expansion/public_key=""
permissions/custom_permissions=PackedStringArray()
permissions/access_network_state=false
"@
[System.IO.File]::WriteAllText((Join-Path $Proj "export_presets.cfg"), $preset, (New-Object System.Text.UTF8Encoding($false)))
$presetPath = Join-Path $Proj "export_presets.cfg"
$presetText = [System.IO.File]::ReadAllText($presetPath, [System.Text.Encoding]::UTF8)
$presetText = $presetText.Replace('package/name="泡泡港回收队"', 'package/name="泡泡港回收队"')
$keyLines = @"
keystore/release="res://keystore/puffport-release.keystore"
keystore/release_user="$keyAlias"
keystore/release_password="$storePwd"
"@
$presetText = $presetText.Replace('custom_template/debug=""', $keyLines + 'custom_template/debug=""')
[System.IO.File]::WriteAllText($presetPath, $presetText, (New-Object System.Text.UTF8Encoding($false)))

if (-not $SkipImport) {
    Write-Host "==> import assets" -ForegroundColor Cyan
    Invoke-Godot @("--headless", "--path", $Proj, "--import") | Out-Null
}
Write-Host "==> refresh icons" -ForegroundColor Cyan
Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/make_icons.gd") | Out-Null

if (-not $SkipGates) {
    Write-Host "==> VERIFY numbers" -ForegroundColor Cyan
    $verify = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/verify_numbers.gd")
    if ($verify -notmatch "VERIFY_OK") { throw "VERIFY_OK missing" }
    Write-Host "==> MOVEMENT 10 rounds"
    $movement = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/movement_probe.gd")
    if ($movement -notmatch "MOVEMENT_OK") { throw "MOVEMENT_OK missing" }
    $movementVisual = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/movement_visual_probe.gd")
    if ($movementVisual -notmatch "MOVEMENT_VISUAL") { throw "MOVEMENT_VISUAL missing" }
    Write-Host "==> DESIGN audit"
    $design = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/design_audit.gd")
    if ($design -notmatch "DESIGN_OK") { throw "DESIGN_OK missing" }
    Write-Host "==> LAYOUT normal+large 16:9"
    $layout169 = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/layout_probe.gd")
    if ($layout169 -notmatch "LAYOUT_OK size=1280x720") { throw "LAYOUT_OK 1280x720 missing" }
    Write-Host "==> LAYOUT normal+large 20:9"
    $layout209 = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/layout_probe.gd", "--", "--layout-size=2560x1080")
    if ($layout209 -notmatch "LAYOUT_OK size=2560x1080") { throw "LAYOUT_OK 2560x1080 missing" }
    Write-Host "==> SIM 20 runs" -ForegroundColor Cyan
    $sim = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tests/sim_headless.gd")
    if ($sim -notmatch "SIM_OK") { throw "SIM_OK missing" }
    Write-Host "==> SYSTEMS" -ForegroundColor Cyan
    $systems = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tests/systems_headless.gd")
    if ($systems -notmatch "SYSTEMS_OK") { throw "SYSTEMS_OK missing" }
    Write-Host "==> FLOW" -ForegroundColor Cyan
    $flow = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tests/flow_headless.gd")
    if ($flow -notmatch "FLOW_OK") { throw "FLOW_OK missing" }
    Write-Host "==> WEAPONS 8" -ForegroundColor Cyan
    $weapons = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tests/weapons_headless.gd")
    if ($weapons -notmatch "WEAPONS_OK") { throw "WEAPONS_OK missing" }
    Write-Host "==> ART footprint" -ForegroundColor Cyan
    $art = Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/art_report.gd")
    if ($art -notmatch "ART_OK") { throw "ART_OK missing" }
    Write-Host "==> CONTENT" -ForegroundColor Cyan
    $content = & $PythonExe (Join-Path $Proj "tools\content_check.py") 2>&1 | Out-String
    Write-Host $content
    if ($content -notmatch "CONTENT_OK") { throw "CONTENT_OK missing" }
    $shotScript = Join-Path $Proj "tools\shot_check.py"
    $shotDir = Join-Path $Proj "docs\shots"
    if ((Test-Path $shotScript) -and (Test-Path (Join-Path $shotDir "ui_home.png"))) {
        Write-Host "==> SHOTS" -ForegroundColor Cyan
        $shots = & $PythonExe $shotScript 2>&1 | Out-String
        Write-Host $shots
        if ($shots -notmatch "SHOT_OK") { throw "SHOT_OK missing" }
    } else {
        Write-Host "==> SHOTS skipped (docs/shots not generated in this clone)" -ForegroundColor Yellow
    }
}

$androidDir = Join-Path $Proj "build\android"
New-Item -ItemType Directory -Force -Path $androidDir | Out-Null
$exportApk = Join-Path $androidDir "Puffport.apk"
if (Test-Path $exportApk) { Remove-Item $exportApk -Force }
Write-Host "==> export Android release APK" -ForegroundColor Cyan
Invoke-Godot @("--headless", "--path", $Proj, "--export-release", "Android", $exportApk) | Out-Null
if (-not (Test-Path $exportApk)) { throw "APK export produced no file" }

Write-Host "==> verify APK" -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "verify_apk.ps1") -Apk $exportApk -ProjectRoot $Proj -ExpectedVersionCode $VersionCode
if ($LASTEXITCODE -ne 0) { throw "APK verification failed" }

$rootApk = Join-Path $Repo ("Puffport-v" + $Version + ".apk")
Copy-Item $exportApk $rootApk -Force
$hash = (Get-FileHash $rootApk -Algorithm SHA256).Hash.ToLower()
$sizeMb = [math]::Round((Get-Item $rootApk).Length / 1MB, 2)
Write-Host ""
Write-Host "BUILD_OK $rootApk" -ForegroundColor Green
Write-Host "SIZE_MB=$sizeMb SHA256=$hash"
