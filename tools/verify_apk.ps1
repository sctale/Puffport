param(
    [Parameter(Mandatory = $true)][string]$Apk,
    [string]$ProjectRoot = "",
    [string]$ExpectedPackage = "",
    [string]$ExpectedLabel = "",
    [string]$ExpectedCertSha256 = "",
    [int]$ExpectedVersionCode = -1
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) { $ProjectRoot = Split-Path -Parent $PSScriptRoot }
$releasePath = Join-Path $ProjectRoot "data\release.json"
if (-not (Test-Path $releasePath)) { throw "data/release.json missing" }
$release = Get-Content -LiteralPath $releasePath -Raw -Encoding UTF8 | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace($ExpectedPackage)) { $ExpectedPackage = [string]$release.package }
if ([string]::IsNullOrWhiteSpace($ExpectedLabel)) { $ExpectedLabel = [string]$release.label }
if ([string]::IsNullOrWhiteSpace($ExpectedCertSha256)) { $ExpectedCertSha256 = [string]$release.certificate_sha256 }
if ($ExpectedCertSha256 -notmatch '^[0-9a-fA-F]{64}$') { throw "release.json certificate_sha256 必须是 SHA-256" }
$ExpectedCertSha256 = $ExpectedCertSha256.ToLower()

$JavaHome = $env:JAVA_HOME
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\java.exe"))) {
    $adoptium = Get-ChildItem "C:\Program Files\Eclipse Adoptium" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "jdk-17*" } | Sort-Object Name -Descending | Select-Object -First 1
    if ($adoptium) { $JavaHome = $adoptium.FullName }
}
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\java.exe"))) { throw "JDK 17 not found; set JAVA_HOME" }
$AndroidSdk = $env:ANDROID_HOME
if (-not $AndroidSdk -or -not (Test-Path $AndroidSdk)) { $AndroidSdk = Join-Path $env:LOCALAPPDATA "Android\Sdk" }
if (-not (Test-Path $AndroidSdk)) { throw "Android SDK not found; set ANDROID_HOME" }
$BuildTools = Join-Path $AndroidSdk "build-tools\36.0.0"
if (-not (Test-Path (Join-Path $BuildTools "aapt2.exe"))) {
    $candidate = Get-ChildItem (Join-Path $AndroidSdk "build-tools") -Directory | Sort-Object Name -Descending | Select-Object -First 1
    if ($candidate) { $BuildTools = $candidate.FullName }
}
$env:JAVA_HOME = $JavaHome
$env:PATH = "$JavaHome\bin;$BuildTools;$env:PATH"

$apk = $Apk
if (-not [System.IO.Path]::IsPathRooted($apk)) { $apk = Join-Path $ProjectRoot $apk }
if (-not (Test-Path $apk)) { throw "APK missing: $apk" }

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
function Fail([string]$message) {
    Write-Host "    APK_CHECK_FAIL $message" -ForegroundColor Red
    $script:fails++
}

Write-Host "==> [1/6] signature + fixed certificate" -ForegroundColor Cyan
$sig = Invoke-Native (Join-Path $BuildTools "apksigner.bat") @("verify", "--verbose", "--print-certs", $apk)
$sigText = $sig.StdOut + $sig.StdErr
Write-Host $sigText.Trim()
$v2 = $sigText -match "v2 scheme \(APK Signature Scheme v2\):\s*true"
$v3 = $sigText -match "v3 scheme \(APK Signature Scheme v3\):\s*true"
$certMatches = @([regex]::Matches($sigText, '(?m)^Signer #1 certificate SHA-256 digest:\s*([0-9a-fA-F]{64})\s*$'))
$certHash = if ($certMatches.Count -eq 1) { $certMatches[0].Groups[1].Value.ToLower() } else { "" }
if ($sig.ExitCode -ne 0) { Fail "apksigner exit=$($sig.ExitCode)" }
if (-not ($v2 -and $v3)) { Fail "APK 必须同时具备 v2/v3 签名" }
if ($certHash -ne $ExpectedCertSha256) { Fail "证书 SHA-256=$certHash expected=$ExpectedCertSha256" }

Write-Host "==> [2/6] package/version/SDK/label/ABI" -ForegroundColor Cyan
$aapt = Invoke-Native (Join-Path $BuildTools "aapt2.exe") @("dump", "badging", $apk)
$badging = $aapt.StdOut + $aapt.StdErr
if ($aapt.ExitCode -ne 0) { Fail "aapt2 badging exit=$($aapt.ExitCode): $badging" }
$pkg = [regex]::Match($badging, "package: name='([^']+)'").Groups[1].Value
$verName = [regex]::Match($badging, "versionName='([^']+)'").Groups[1].Value
$verCodeText = [regex]::Match($badging, "versionCode='(\d+)'").Groups[1].Value
$verCode = if ($verCodeText) { [int]$verCodeText } else { -1 }
$abi = [regex]::Match($badging, "native-code:\s*'([^']+)'").Groups[1].Value
$minSdkText = [regex]::Match($badging, "sdkVersion:'(\d+)'").Groups[1].Value
$targetSdkText = [regex]::Match($badging, "targetSdkVersion:'(\d+)'").Groups[1].Value
$label = [regex]::Match($badging, "(?m)^application-label:'([^']*)'").Groups[1].Value
$pg = [System.IO.File]::ReadAllText((Join-Path $ProjectRoot "project.godot"), [System.Text.Encoding]::UTF8)
$projectVersion = [regex]::Match($pg, 'config/version="([^"]+)"').Groups[1].Value
Write-Host "    package=$pkg version=$verName code=$verCode abi=$abi minSdk=$minSdkText targetSdk=$targetSdkText label=$label"
if ($pkg -ne $ExpectedPackage) { Fail "package=$pkg expected=$ExpectedPackage" }
if ($verName -ne $projectVersion) { Fail "versionName=$verName project=$projectVersion" }
$releaseVersions = @($release.PSObject.Properties | Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' })
$mapping = @($releaseVersions | Where-Object { $_.Name -eq $projectVersion })
if ($mapping.Count -ne 1) { Fail "release.json 缺少 $projectVersion 映射" }
else {
    $mappedCode = [int]$mapping[0].Value
    if ($verCode -ne $mappedCode) { Fail "versionCode=$verCode release.json=$mappedCode" }
    if ($ExpectedVersionCode -ge 0 -and $verCode -ne $ExpectedVersionCode) { Fail "versionCode=$verCode expected=$ExpectedVersionCode" }
    $previousCodes = @($releaseVersions | Where-Object { [version]$_.Name -lt [version]$projectVersion } | ForEach-Object { [int]$_.Value })
    if ($previousCodes.Count -gt 0 -and $verCode -le ($previousCodes | Measure-Object -Maximum).Maximum) {
        Fail "versionCode=$verCode 未大于上一发布值 $((($previousCodes | Measure-Object -Maximum).Maximum))"
    }
}
if ($abi -ne "arm64-v8a") { Fail "native-code=$abi expected=arm64-v8a" }
if ($label -ne $ExpectedLabel) { Fail "label=$label expected=$ExpectedLabel" }

Write-Host "==> [3/6] permissions + landscape" -ForegroundColor Cyan
$permissions = @([regex]::Matches($badging, "(?m)^uses-permission:\s*name='([^']+)'") | ForEach-Object { $_.Groups[1].Value })
Write-Host "    permissions=$($permissions -join ',')"
if ($permissions -contains "android.permission.INTERNET") { Fail "INTERNET permission must be absent" }
if ($permissions -contains "android.permission.ACCESS_NETWORK_STATE") { Fail "ACCESS_NETWORK_STATE must be absent" }
$xml = Invoke-Native (Join-Path $BuildTools "aapt2.exe") @("dump", "xmltree", "--file", "AndroidManifest.xml", $apk)
$manifestText = $xml.StdOut + $xml.StdErr
if ($xml.ExitCode -ne 0) { Fail "aapt2 xmltree exit=$($xml.ExitCode)" }
$manifestMinSdk = [regex]::Match($manifestText, 'minSdkVersion\(0x0101020c\)=(\d+)').Groups[1].Value
$manifestTargetSdk = [regex]::Match($manifestText, 'targetSdkVersion\(0x01010270\)=(\d+)').Groups[1].Value
if ([string]::IsNullOrWhiteSpace($minSdkText)) { $minSdkText = $manifestMinSdk }
if ([string]::IsNullOrWhiteSpace($targetSdkText)) { $targetSdkText = $manifestTargetSdk }
if ($manifestMinSdk -ne [string]$release.min_sdk) { Fail "minSdk=$manifestMinSdk expected=$($release.min_sdk)" }
if ($manifestTargetSdk -ne [string]$release.target_sdk) { Fail "targetSdk=$manifestTargetSdk expected=$($release.target_sdk)" }
if ($manifestText -notmatch "screenOrientation\(0x0101001e\)=0") { Fail "manifest 未确认 landscape screenOrientation=0" }

Write-Host "==> [4/6] size + APK SHA-256" -ForegroundColor Cyan
$size = (Get-Item $apk).Length
$range = @($release.apk_size_range_bytes)
if ($range.Count -ne 2 -or $size -lt [int]$range[0] -or $size -gt [int]$range[1]) { Fail "APK size=$size outside release.json range" }
$apkHash = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLower()
Write-Host "    bytes=$size sha256=$apkHash"

Write-Host "==> [5/6] zipalign" -ForegroundColor Cyan
$align = Invoke-Native (Join-Path $BuildTools "zipalign.exe") @("-c", "-v", "4", $apk)
if ($align.ExitCode -eq 0) { Write-Host "    zipalign OK" -ForegroundColor Green }
else { Fail "zipalign exit=$($align.ExitCode): $($align.StdOut + $align.StdErr)" }

Write-Host "==> [6/6] release mapping consistency" -ForegroundColor Cyan
if ($verName -ne $projectVersion -or $mapping.Count -ne 1) { Fail "APK/project/release.json 版本三元不一致" }
if ($fails -eq 0) {
    Write-Host ""
    Write-Host "APK_OK count=1 pkg=$pkg version=$verName code=$verCode abi=$abi cert_sha256=$certHash" -ForegroundColor Green
    exit 0
} else {
    Write-Host ""
    Write-Host "APK_FAIL issues=$fails" -ForegroundColor Red
    exit 1
}
