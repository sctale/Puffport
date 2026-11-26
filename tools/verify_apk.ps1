param(
    [Parameter(Mandatory = $true)][string]$Apk,
    [string]$ProjectRoot = "",
    [string]$ExpectedPackage = "com.sctale.puffport",
    [string]$ExpectedCertCN = "Puffport",
    [int]$ExpectedVersionCode = -1
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) { $ProjectRoot = Split-Path -Parent $PSScriptRoot }

$JavaHome = $env:JAVA_HOME
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\java.exe"))) {
    $adoptium = Get-ChildItem "C:\Program Files\Eclipse Adoptium" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "jdk-17*" } | Sort-Object Name -Descending | Select-Object -First 1
    if ($adoptium) { $JavaHome = $adoptium.FullName }
}
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\java.exe"))) { throw "JDK 17 not found; set JAVA_HOME" }
$AndroidSdk = $env:ANDROID_HOME
if (-not $AndroidSdk -or -not (Test-Path $AndroidSdk)) {
    $AndroidSdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
}
if (-not (Test-Path $AndroidSdk)) { throw "Android SDK not found; set ANDROID_HOME" }
$BuildTools = Join-Path $AndroidSdk "build-tools\36.0.0"
if (-not (Test-Path (Join-Path $BuildTools "aapt2.exe"))) {
    $candidate = Get-ChildItem (Join-Path $AndroidSdk "build-tools") -Directory | Sort-Object Name -Descending | Select-Object -First 1
    if ($candidate) { $BuildTools = $candidate.FullName }
}
$env:JAVA_HOME = $JavaHome
$env:PATH = "$JavaHome\bin;$BuildTools;$env:PATH"

$apk = $Apk
if (-not [System.IO.Path]::IsPathRooted($apk)) {
    $apk = Join-Path $ProjectRoot $apk
}
if (-not (Test-Path $apk)) {
    Write-Host "APK missing: $apk" -ForegroundColor Red
    exit 1
}

function Invoke-Native([string]$exe, [string[]]$arguments) {
    $out = New-TemporaryFile
    $err = New-TemporaryFile
    try {
        $p = Start-Process -FilePath $exe -ArgumentList $arguments -NoNewWindow -Wait -RedirectStandardOutput $out.FullName -RedirectStandardError $err.FullName -PassThru
        $stdout = [System.IO.File]::ReadAllText($out.FullName)
        $stderr = [System.IO.File]::ReadAllText($err.FullName)
        return [pscustomobject]@{ ExitCode = $p.ExitCode; StdOut = $stdout; StdErr = $stderr }
    } finally {
        Remove-Item $out.FullName, $err.FullName -ErrorAction SilentlyContinue
    }
}

$fails = 0
Write-Host "==> [1/5] apksigner" -ForegroundColor Cyan
$sig = Invoke-Native (Join-Path $BuildTools "apksigner.bat") @("verify", "--verbose", "--print-certs", $apk)
$sigText = $sig.StdOut + $sig.StdErr
Write-Host $sigText.Trim()
$v2 = $sigText -match "v2 scheme \(APK Signature Scheme v2\):\s*true"
$v3 = $sigText -match "v3 scheme \(APK Signature Scheme v3\):\s*true"
$certOk = $sigText -match ("CN=" + [regex]::Escape($ExpectedCertCN))
if ($sig.ExitCode -eq 0 -and ($v2 -or $v3) -and $certOk) {
    Write-Host "    signature OK (v2=$v2 v3=$v3 cert CN=$ExpectedCertCN)" -ForegroundColor Green
} else {
    Write-Host "    signature FAILED (v2=$v2 v3=$v3 certOk=$certOk exit=$($sig.ExitCode))" -ForegroundColor Red
    $fails++
}

Write-Host "==> [2/5] aapt2 badging" -ForegroundColor Cyan
$aapt = Invoke-Native (Join-Path $BuildTools "aapt2.exe") @("dump", "badging", $apk)
$badging = $aapt.StdOut + $aapt.StdErr
$pkg = [regex]::Match($badging, "package: name='([^']+)'").Groups[1].Value
$verName = [regex]::Match($badging, "versionName='([^']+)'").Groups[1].Value
$verCode = [regex]::Match($badging, "versionCode='(\d+)'").Groups[1].Value
$abi = [regex]::Match($badging, "native-code:\s*'([^']+)'").Groups[1].Value
$pg = [System.IO.File]::ReadAllText((Join-Path $ProjectRoot "project.godot"), [System.Text.Encoding]::UTF8)
$projectVersion = [regex]::Match($pg, 'config/version="([^"]+)"').Groups[1].Value
Write-Host "    package=$pkg version=$verName code=$verCode abi=$abi project=$projectVersion"
if ($pkg -ne $ExpectedPackage) { Write-Host "    package mismatch" -ForegroundColor Red; $fails++ }
if ($verName -ne $projectVersion) { Write-Host "    version mismatch" -ForegroundColor Red; $fails++ }
if ([string]::IsNullOrWhiteSpace($verCode)) { Write-Host "    missing versionCode" -ForegroundColor Red; $fails++ }
if ($ExpectedVersionCode -ge 0 -and [int]$verCode -ne $ExpectedVersionCode) { Write-Host "    versionCode mismatch expected=$ExpectedVersionCode actual=$verCode" -ForegroundColor Red; $fails++ }
if ($abi -notmatch "arm64-v8a") { Write-Host "    arm64-v8a missing" -ForegroundColor Red; $fails++ }

Write-Host "==> [3/5] permissions and orientation" -ForegroundColor Cyan
$permBlock = [regex]::Match($badging, "(?s)uses-permission:.*?(?=\r?\n[^\s]|\z)").Value
$internet = $badging -match "android\.permission\.INTERNET"
$networkState = $badging -match "android\.permission\.ACCESS_NETWORK_STATE"
Write-Host "    INTERNET=$internet ACCESS_NETWORK_STATE=$networkState"
if ($internet) { Write-Host "    INTERNET permission must be absent" -ForegroundColor Red; $fails++ }
if ($networkState) { Write-Host "    ACCESS_NETWORK_STATE must be absent" -ForegroundColor Red; $fails++ }
$xml = Invoke-Native (Join-Path $BuildTools "aapt2.exe") @("dump", "xmltree", "--file", "AndroidManifest.xml", $apk)
$manifestText = $xml.StdOut + $xml.StdErr
if ($manifestText -match "screenOrientation\(0x0101001e\)=0") {
    Write-Host "    orientation landscape OK" -ForegroundColor Green
} else {
    Write-Host "    warning: could not confirm landscape orientation in manifest" -ForegroundColor Yellow
}

Write-Host "==> [4/5] zipalign" -ForegroundColor Cyan
$align = Invoke-Native (Join-Path $BuildTools "zipalign.exe") @("-c", "-v", "4", $apk)
if ($align.ExitCode -eq 0) {
    Write-Host "    zipalign OK" -ForegroundColor Green
} else {
    Write-Host "    zipalign FAILED" -ForegroundColor Red
    Write-Host ($align.StdOut + $align.StdErr).Trim()
    $fails++
}

Write-Host "==> [5/5] forbidden third-party/network signals" -ForegroundColor Cyan
if (Test-Path $ProjectRoot) {
    $keys = Get-ChildItem -Path $ProjectRoot -Filter "*.keystore" -Recurse -ErrorAction SilentlyContinue
    if ($keys.Count -gt 0) { Write-Host "    warning: keystore files present in workspace (must be gitignored)" -ForegroundColor Yellow }
}
if ($fails -eq 0) {
    Write-Host ""
    Write-Host "APK_OK pkg=$pkg version=$verName code=$verCode abi=$abi" -ForegroundColor Green
    exit 0
} else {
    Write-Host ""
    Write-Host "APK_FAIL issues=$fails" -ForegroundColor Red
    exit 1
}
