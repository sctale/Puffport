param(
    [Parameter(Mandatory = $true)][ValidateRange(1, 2100000000)][int]$VersionCode,
    [switch]$SkipImport,
    [switch]$GateOnly,
    [switch]$GateSelfTest,
    [string]$PythonExe = ""
)

$ErrorActionPreference = "Stop"
$Repo = Split-Path -Parent $PSScriptRoot
$Proj = $Repo
$Godot = (Get-Command godot -ErrorAction SilentlyContinue).Source
if (-not $Godot) { throw "godot not found in PATH; install Godot 4.7.2 or add it to PATH" }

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
$releasePath = Join-Path $Proj "data\release.json"
if (-not (Test-Path $releasePath)) { throw "data/release.json missing" }
$release = Get-Content -LiteralPath $releasePath -Raw -Encoding UTF8 | ConvertFrom-Json
$releaseVersions = @($release.PSObject.Properties | Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' })
$mapping = $releaseVersions | Where-Object { $_.Name -eq $Version }
if (-not $mapping) { throw "release.json 缺少版本 $Version 的 VersionCode 映射" }
$ExpectedVersionCode = [int]$mapping.Value
if ($VersionCode -ne $ExpectedVersionCode) { throw "VersionCode=$VersionCode 与 release.json 的 $Version=$ExpectedVersionCode 不一致" }
$previousCodes = @($releaseVersions | Where-Object { [version]$_.Name -lt [version]$Version } | ForEach-Object { [int]$_.Value })
if ($previousCodes.Count -gt 0 -and $VersionCode -le ($previousCodes | Measure-Object -Maximum).Maximum) {
    throw "VersionCode 必须大于上一发布值 $($previousCodes | Measure-Object -Maximum).Maximum)"
}
$head = "unknown"
try {
    $head = (& git -C $Repo rev-parse HEAD 2>$null | Select-Object -First 1)
    if ($LASTEXITCODE -ne 0) { $head = "unknown" }
} catch { $head = "unknown" }

$expectedPath = Join-Path $PSScriptRoot "expected_counts.json"
if (-not (Test-Path $expectedPath)) { throw "tools/expected_counts.json missing" }
$expectedCounts = Get-Content -LiteralPath $expectedPath -Raw -Encoding UTF8 | ConvertFrom-Json
$gateResults = @()
$gateStart = [DateTime]::UtcNow

function Add-GateResult([string]$token, [string]$status, [int]$expected, [int]$actual, [string]$evidence, [string]$error) {
    $script:gateResults += [pscustomobject][ordered]@{
        token = $token; status = $status; expected_min = $expected; actual = $actual
        evidence = $evidence; error = $error
    }
}

function Assert-GateCount([string]$token, [string]$output, [string]$expectedKey) {
    $lines = @([regex]::Matches($output, "(?m)^" + [regex]::Escape($token) + "\b[^\r\n]*") | ForEach-Object { $_.Value.Trim() })
    if ($lines.Count -eq 0) { throw "$token missing" }
    $line = $lines[-1]
    $match = [regex]::Match($line, '\b(?:count|checks|runs|steps|files|frames)=(\d+)\b')
    if (-not $match.Success) { throw "$token missing numeric count: $line" }
    $actual = [int]$match.Groups[1].Value
    $key = if ([string]::IsNullOrWhiteSpace($expectedKey)) { $token } else { $expectedKey }
    if (-not $expectedCounts.PSObject.Properties.Name.Contains($key)) { throw "expected_counts.json missing $key" }
    $expected = [int]$expectedCounts.$key
    if ($actual -lt $expected) { throw "$key count=$actual < expected minimum $expected; $line" }
    Add-GateResult $token "PASS" $expected $actual $line ""
    Write-Host "$token count=$actual minimum=$expected" -ForegroundColor Green
    Write-Host "GATE_OK $token count=$actual minimum=$expected" -ForegroundColor Green
}

function Invoke-Gate([string]$label, [string]$token, [string]$expectedKey, [string[]]$arguments) {
    Write-Host "==> $label" -ForegroundColor Cyan
    try {
        $output = Invoke-Godot $arguments
        Assert-GateCount $token $output $expectedKey
        return $output
    } catch {
        Add-GateResult $token "FAIL" -1 -1 "" $_.Exception.Message
        throw
    }
}

function Invoke-PythonGate([string]$label, [string]$token, [string]$expectedKey, [string]$script, [string[]]$arguments) {
    Write-Host "==> $label" -ForegroundColor Cyan
    try {
        $old = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $output = & $PythonExe $script @arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
        $ErrorActionPreference = $old
        Write-Host $output
        if ($code -ne 0) { throw "$token python exited $code" }
        Assert-GateCount $token $output $expectedKey
        return $output
    } catch {
        Add-GateResult $token "FAIL" -1 -1 "" $_.Exception.Message
        throw
    }
}

if ($GateSelfTest) {
    Assert-GateCount "VERIFY_OK" "VERIFY_OK count=497" ""
    Assert-GateCount "MOVEMENT_VISUAL" "MOVEMENT_VISUAL frames=7" ""
    Assert-GateCount "SURVIVE_OK" "SURVIVE_OK runs=20 success=12" ""
    $negativeCases = @(
        @{ token = "VERIFY_OK"; output = "VERIFY_OK count=496"; key = "" },
        @{ token = "SHOT_OK"; output = "no token"; key = "" },
        @{ token = "A11Y_OK"; output = "A11Y_OK"; key = "" }
    )
    foreach ($case in $negativeCases) {
        $rejected = $false
        try { Assert-GateCount $case.token $case.output $case.key } catch { $rejected = $true }
        if (-not $rejected) { throw "GATE_SELFTEST_FAIL 未拒绝反例: $($case.output)" }
    }
    $report = [ordered]@{
        schema_version = 1; version = $Version; version_code = $VersionCode; git_head = $head
        save_profile = "qa"; started_utc = $gateStart.ToString("o"); finished_utc = [DateTime]::UtcNow.ToString("o")
        status = "PASS"; gates = @($gateResults); negative_cases = $negativeCases.Count
    }
    $buildDir = Join-Path $Repo "build"
    New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $buildDir "gate-report.json"), ($report | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "GATE_SELFTEST_OK count=6 report=build/gate-report.json" -ForegroundColor Green
    return
}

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
if ([string]::IsNullOrWhiteSpace($PythonExe) -or -not (Test-Path $PythonExe)) { throw "python not found; pass -PythonExe" }
Write-Host "==> Puffport $Version / versionCode $VersionCode / HEAD $head" -ForegroundColor Cyan

try {
    if (-not $SkipImport) {
        Write-Host "==> import assets" -ForegroundColor Cyan
        Invoke-Godot @("--headless", "--path", $Proj, "--import") | Out-Null
    }
    $qaArgs = @("--", "--save-profile=qa")
    Invoke-Gate "VERIFY numbers" "VERIFY_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tools/verify_numbers.gd") + $qaArgs)
    Invoke-Gate "MOVEMENT 10 rounds" "MOVEMENT_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tools/movement_probe.gd") + $qaArgs)
    Invoke-Gate "MOVEMENT visual" "MOVEMENT_VISUAL" "" (@("--headless", "--path", $Proj, "--script", "res://tools/movement_visual_probe.gd") + $qaArgs)
    Invoke-Gate "DESIGN audit" "DESIGN_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tools/design_audit.gd") + $qaArgs)
    Invoke-Gate "LAYOUT normal+large 16:9" "LAYOUT_OK" "LAYOUT_OK:1280x720" (@("--headless", "--path", $Proj, "--script", "res://tools/layout_probe.gd") + $qaArgs)
    Invoke-Gate "LAYOUT normal+large 20:9" "LAYOUT_OK" "LAYOUT_OK:2400x1080" (@("--headless", "--path", $Proj, "--script", "res://tools/layout_probe.gd", "--", "--layout-size=2400x1080", "--save-profile=qa"))
    Invoke-Gate "SIM 20 runs" "SIM_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tests/sim_headless.gd") + $qaArgs)
    $survivalScript = Join-Path $Proj "tests\survival_headless.gd"
    if (-not (Test-Path $survivalScript)) {
        Add-GateResult "SURVIVE_OK" "FAIL" 20 -1 "" "tests/survival_headless.gd 尚未由 survival agent 提供"
        throw "SURVIVE_OK missing: tests/survival_headless.gd 尚未由 survival agent 提供"
    }
    $survival = Invoke-Gate "SURVIVE 20 real runs" "SURVIVE_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tests/survival_headless.gd") + $qaArgs)
    $successMatch = [regex]::Match($survival, '(?m)^SURVIVE_OK\b[^\r\n]*\bsuccess=(\d+)\b')
    if (-not $successMatch.Success -or [int]$successMatch.Groups[1].Value -lt 12) { throw "SURVIVE_OK success 必须 >= 12" }
    Invoke-Gate "SYSTEMS" "SYSTEMS_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tests/systems_headless.gd") + $qaArgs)
    Invoke-Gate "SAVE migration" "SAVE_MIGRATE_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tests/save_migrate_headless.gd") + $qaArgs)
    Invoke-Gate "FLOW" "FLOW_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tests/flow_headless.gd") + $qaArgs)
    Invoke-Gate "UI copy contract" "UI_TEXT_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tools/ui_text_gate.gd") + $qaArgs)
    Invoke-Gate "WEAPONS 8" "WEAPONS_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tests/weapons_headless.gd") + $qaArgs)
    Write-Host "==> WEAPON FX lifecycle" -ForegroundColor Cyan
    try {
        $fx = Invoke-Godot (@("--headless", "--path", $Proj, "--script", "res://tools/weapon_fx_probe.gd") + $qaArgs)
        $evidence = @([regex]::Matches($fx, '(?m)^WEAPON_FX_EVIDENCE\s+(\S+).*?\bshot=true\b.*?\btail=0\b') | ForEach-Object { $_.Groups[1].Value })
        if ($evidence.Count -ne 8 -or @($evidence | Select-Object -Unique).Count -ne 8) { throw "WEAPON_FX_OK 需要 8 把不同枪的 shot=true/tail=0 证据" }
        Assert-GateCount "WEAPON_FX_OK" $fx ""
    } catch {
        Add-GateResult "WEAPON_FX_OK" "FAIL" -1 -1 "" $_.Exception.Message
        throw
    }
    $artOutput = Invoke-Gate "ART footprint" "ART_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tools/art_report.gd") + $qaArgs)
    Assert-GateCount "PERF_OK" $artOutput ""
    Invoke-PythonGate "CONTENT" "CONTENT_OK" "" (Join-Path $Proj "tools\content_check.py") @()
    Invoke-PythonGate "SHOTS freshness+sidecar" "SHOT_OK" "" (Join-Path $PSScriptRoot "shot_check.py") @()
    Invoke-Gate "ACCESSIBILITY controls" "A11Y_OK" "" (@("--headless", "--path", $Proj, "--script", "res://tools/accessibility_probe.gd") + $qaArgs)
    Write-Host "==> ACCESSIBILITY native elements (windowed)" -ForegroundColor Cyan
    try {
        $a11yNative = Invoke-Godot @("--path", $Proj, "--resolution", "1280x720", "--quit-after", "900", "--script", "res://tools/accessibility_probe.gd", "--", "--save-profile=qa", "--require-native")
        if ($a11yNative -notmatch 'A11Y_NATIVE supported=true') { throw "窗口模式 AccessibilityServer 不可用，无法验证原生 ROLE_DIALOG" }
        Assert-GateCount "A11Y_OK" $a11yNative "A11Y_OK"
    } catch {
        Add-GateResult "A11Y_NATIVE" "FAIL" -1 -1 "" $_.Exception.Message
        throw
    }
} catch {
    $gateError = $_.Exception.Message
    $buildDir = Join-Path $Repo "build"
    New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
    $report = [ordered]@{
        schema_version = 1; version = $Version; version_code = $VersionCode; git_head = $head
        save_profile = "qa"; started_utc = $gateStart.ToString("o"); finished_utc = [DateTime]::UtcNow.ToString("o")
        status = "FAIL"; error = $gateError; gates = @($gateResults)
    }
    [System.IO.File]::WriteAllText((Join-Path $buildDir "gate-report.json"), ($report | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))
    throw
}

$buildDir = Join-Path $Repo "build"
New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
$report = [ordered]@{
    schema_version = 1; version = $Version; version_code = $VersionCode; git_head = $head
    save_profile = "qa"; started_utc = $gateStart.ToString("o"); finished_utc = [DateTime]::UtcNow.ToString("o")
    status = "PASS"; gates = @($gateResults)
}
[System.IO.File]::WriteAllText((Join-Path $buildDir "gate-report.json"), ($report | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "GATES_OK count=$($gateResults.Count) report=build/gate-report.json" -ForegroundColor Green
if ($GateOnly) { return }

$AndroidSdk = $env:ANDROID_HOME
if (-not $AndroidSdk -or -not (Test-Path $AndroidSdk)) { $AndroidSdk = Join-Path $env:LOCALAPPDATA "Android\Sdk" }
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

$propPath = Join-Path $Repo "keystore.properties"
if (-not (Test-Path $propPath)) { throw "keystore.properties missing" }
$props = @{}
foreach ($line in [System.IO.File]::ReadAllLines($propPath, [System.Text.Encoding]::UTF8)) {
    if ($line -match '^(.*?)=(.*)$') { $props[$matches[1].Trim()] = $matches[2].Trim() }
}
if (-not $props.ContainsKey("storePassword") -or -not $props.ContainsKey("keyAlias")) { throw "keystore.properties missing storePassword/keyAlias" }
$keyAlias = $props["keyAlias"]
$storePwd = $props["storePassword"]
$keystoreFile = Join-Path $Repo "keystore\puffport-release.keystore"
if (-not (Test-Path $keystoreFile)) { throw "release keystore missing" }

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
exclude_filter="build/*,.godot/*,tests/*,tools/*,specs/*,docs/*,reference/*,keystore/*,art_src/*,dist/*,.adbtmp/*,spark-output/*,*.apk,assets/fonts/NotoSansSC-VF.ttf,assets/audio/bgm_port.wav,assets/previews/*"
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
$keyLines = @"
keystore/release="res://keystore/puffport-release.keystore"
keystore/release_user="$keyAlias"
keystore/release_password="$storePwd"
"@
$presetText = $presetText.Replace('custom_template/debug=""', ($keyLines.TrimEnd() + "`r`n") + 'custom_template/debug=""')
[System.IO.File]::WriteAllText($presetPath, $presetText, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "==> refresh icons" -ForegroundColor Cyan
Invoke-Godot @("--headless", "--path", $Proj, "--script", "res://tools/make_icons.gd") | Out-Null

$androidDir = Join-Path $Proj "build\android"
New-Item -ItemType Directory -Force -Path $androidDir | Out-Null
$exportApk = Join-Path $androidDir "Puffport.apk"
if (Test-Path $exportApk) { Remove-Item $exportApk -Force }
Write-Host "==> export Android release APK (local only)" -ForegroundColor Cyan
Invoke-Godot @("--headless", "--path", $Proj, "--export-release", "Android", $exportApk) | Out-Null
if (-not (Test-Path $exportApk)) { throw "APK export produced no file" }

Write-Host "==> verify APK" -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "verify_apk.ps1") -Apk $exportApk -ProjectRoot $Proj -ExpectedVersionCode $VersionCode
if ($LASTEXITCODE -ne 0) { throw "APK verification failed" }
Add-GateResult "APK_OK" "PASS" 1 1 "APK_OK" ""
$report.status = "PASS"
$report.finished_utc = [DateTime]::UtcNow.ToString("o")
$report.gates = @($gateResults)
[System.IO.File]::WriteAllText((Join-Path $buildDir "gate-report.json"), ($report | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))

$rootApk = Join-Path $Repo ("Puffport-v" + $Version + ".apk")
Copy-Item $exportApk $rootApk -Force
$apkItem = Get-Item $rootApk
$hash = (Get-FileHash $rootApk -Algorithm SHA256).Hash.ToLower()
$distDir = Join-Path $Repo "dist"
New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$dist = [ordered]@{
    version = $Version; version_code = $VersionCode; package = $release.package; label = $release.label
    apk = $apkItem.Name; bytes = $apkItem.Length; sha256 = $hash
    certificate_sha256 = $release.certificate_sha256; abi = "arm64-v8a"
    min_sdk = [int]$release.min_sdk; target_sdk = [int]$release.target_sdk; orientation = "landscape"
    git_head = $head; built_utc = [DateTime]::UtcNow.ToString("o"); gate_report = "build/gate-report.json"
}
[System.IO.File]::WriteAllText((Join-Path $distDir ("Puffport-v" + $Version + ".json")), ($dist | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
[System.IO.File]::WriteAllText((Join-Path $distDir "SHA256SUMS"), ("$hash  " + $apkItem.Name + "`n"), (New-Object System.Text.UTF8Encoding($false)))
Write-Host ""
Write-Host "BUILD_OK $rootApk" -ForegroundColor Green
Write-Host "SIZE_MB=$([math]::Round($apkItem.Length / 1MB, 2)) SHA256=$hash"
