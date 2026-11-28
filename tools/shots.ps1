param(
    [string]$Godot = "",
    [int]$Seed = 7070,
    [string]$SaveProfile = "qa",
    [string]$PythonExe = "",
    [switch]$ValidateOnly,
    [switch]$SkipCheck
)

$ErrorActionPreference = "Stop"
$Repo = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($Godot)) {
    $Godot = (Get-Command godot -ErrorAction SilentlyContinue).Source
}
if ([string]::IsNullOrWhiteSpace($Godot)) { throw "godot not found in PATH" }
if ($SaveProfile -notmatch '^[A-Za-z0-9_-]+$') { throw "invalid -SaveProfile" }

function Read-ShotPlan {
    $path = Join-Path $Repo "design.qa.yaml"
    if (-not (Test-Path $path)) { throw "missing design.qa.yaml" }
    $inScreens = $false
    $current = $null
    $plan = @()
    foreach ($line in [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)) {
        if ($line -match '^screens:\s*$') { $inScreens = $true; continue }
        if ($inScreens -and $line -and $line -notmatch '^\s') { break }
        if (-not $inScreens) { continue }
        if ($line -match '^  ([A-Za-z0-9_-]+):\s*$') {
            $current = [ordered]@{ name = $matches[1]; command = ""; viewport = ""; artifact = "" }
            $plan += $current
            continue
        }
        if ($null -eq $current) { continue }
        if ($line -match '^    command:\s*(.+?)\s*$') { $current.command = $matches[1].Trim('"', "'") }
        if ($line -match '^    viewport:\s*\[(\d+),\s*(\d+)\]\s*$') { $current.viewport = "$($matches[1])x$($matches[2])" }
        if ($line -match '^    artifact:\s*(.+?)\s*$') { $current.artifact = $matches[1].Trim('"', "'") }
    }
    if ($plan.Count -eq 0) { throw "design.qa.yaml contains no screens" }
    # SPEC-0015 的 keyart 是第 18 张；旧 YAML 漏登记时仍由同一入口补齐。
    if (-not ($plan.name -contains "keyart")) {
        $plan += [ordered]@{ name = "keyart"; command = "godot --path . -- --shot=keyart"; viewport = "1280x720"; artifact = "docs/shots/ui_keyart.png" }
    }
    foreach ($entry in $plan) {
        if (-not $entry.command -or -not $entry.viewport -or -not $entry.artifact) { throw "incomplete shot entry: $($entry.name)" }
        if ($entry.command -notmatch '^godot --path \. -- (?<args>.+)$') { throw "unsupported shot command: $($entry.command)" }
        if ($entry.artifact -notmatch '^docs/shots/ui_[A-Za-z0-9_-]+\.png$') { throw "unsafe artifact: $($entry.artifact)" }
        if ($entry.command -notmatch [regex]::Escape("--shot=$($entry.name)")) { throw "shot name/command mismatch: $($entry.name)" }
    }
    return $plan
}

function Invoke-Shot($entry) {
    $argsText = ($entry.command -replace '^godot --path \. -- ', '')
    $arguments = @("--path", $Repo, "--resolution", $entry.viewport, "--quit-after", "600", "--", $argsText, "--seed=$Seed", "--save-profile=$SaveProfile")
    $stdout = New-TemporaryFile
    $stderr = New-TemporaryFile
    try {
        $process = Start-Process -FilePath $Godot -ArgumentList $arguments -WorkingDirectory $Repo -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout.FullName -RedirectStandardError $stderr.FullName
        $out = [System.IO.File]::ReadAllText($stdout.FullName)
        $err = [System.IO.File]::ReadAllText($stderr.FullName)
        Write-Host $out.Trim()
        if ($err.Trim()) { Write-Host $err.Trim() }
        if ($process.ExitCode -ne 0) { throw "shot $($entry.name) exited $($process.ExitCode)" }
        if ($out -notmatch 'SHOT_SAVED .*err=0') { throw "shot $($entry.name) missing SHOT_SAVED err=0" }
        $image = Join-Path $Repo $entry.artifact
        $sidecar = [System.IO.Path]::ChangeExtension($image, ".json")
        if (-not (Test-Path $image)) { throw "shot $($entry.name) missing image" }
        if (-not (Test-Path $sidecar)) { throw "shot $($entry.name) missing sidecar" }
    } finally {
        Remove-Item $stdout.FullName, $stderr.FullName -ErrorAction SilentlyContinue
    }
}

$plan = Read-ShotPlan
Write-Host "SHOT_PLAN count=$($plan.Count) seed=$Seed profile=$SaveProfile"
if ($ValidateOnly) {
    foreach ($entry in $plan) { Write-Host "SHOT_ENTRY $($entry.name) $($entry.viewport) $($entry.artifact)" }
    Write-Host "SHOT_PLAN_OK count=$($plan.Count)"
    exit 0
}

$shotDir = Join-Path $Repo "docs\shots"
New-Item -ItemType Directory -Force -Path $shotDir | Out-Null
# 只清理本清单生成的 UI 图与 sidecar，保留录屏和武器特效证据。
foreach ($entry in $plan) {
    $image = Join-Path $Repo $entry.artifact
    $sidecar = [System.IO.Path]::ChangeExtension($image, ".json")
    Remove-Item $image, $sidecar -Force -ErrorAction SilentlyContinue
}
foreach ($entry in $plan) {
    Write-Host "==> shot $($entry.name)" -ForegroundColor Cyan
    Invoke-Shot $entry
}
if (-not $SkipCheck) {
    if ([string]::IsNullOrWhiteSpace($PythonExe)) {
        $candidatePython = Get-Command python -ErrorAction SilentlyContinue
        if ($candidatePython -and $candidatePython.Source -notmatch "WindowsApps|Windows\\System32") {
            $PythonExe = $candidatePython.Source
        } elseif (Test-Path "C:\Program Files\Python313\python.exe") {
            $PythonExe = "C:\Program Files\Python313\python.exe"
        } else {
            $candidatePy = Get-Command py -ErrorAction SilentlyContinue
            if ($candidatePy) { $PythonExe = $candidatePy.Source }
        }
    }
    if ([string]::IsNullOrWhiteSpace($PythonExe)) { throw "python not found" }
    & $PythonExe (Join-Path $PSScriptRoot "shot_check.py")
    if ($LASTEXITCODE -ne 0) { throw "shot_check failed" }
}
Write-Host "SHOTS_OK count=$($plan.Count)"
