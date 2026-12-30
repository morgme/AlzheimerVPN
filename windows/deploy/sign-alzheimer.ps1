param([switch]$Initialize, [string]$InputApk)
$ErrorActionPreference = 'Stop'
$workspace = Split-Path (Split-Path $PSScriptRoot)
$tools = Join-Path $workspace 'tools'
$env:JAVA_HOME = (Get-ChildItem "$tools/jdk-17*" -Directory | Select-Object -First 1).FullName
$platform = "$tools/sdk/build-tools/36.0.0"
if (!$InputApk) { $InputApk = "$workspace/AlzheimerVPN-Android11-arm64-v8a.apk" }
$metadata = & "$platform/aapt.exe" dump badging $inputApk
if ($LASTEXITCODE -or $metadata -match '^application-debuggable' -or
    $metadata[0] -notmatch "^package: name='org.alzheimervpn.android' versionCode='(\d+)'") {
    throw 'Unexpected package or debuggable build'
}
$version = $Matches[1]
$outputApk = "$workspace/AlzheimerVPN-$version-release-arm64.apk"
$vault = Join-Path $tools 'alzheimer-signing'
$key = Join-Path $vault 'release.p12'
$protected = Join-Path $vault 'password.dpapi'
if (!$IsWindows) { throw 'Use PowerShell 7 on Windows with the signing account.' }
if ($Initialize) {
    if (Test-Path -LiteralPath $vault) { throw 'Signing directory already exists. Refusing to replace it.' }
    New-Item -ItemType Directory -Path $vault | Out-Null
    $sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    & icacls.exe $vault /inheritance:r /grant:r "*$($sid):(OI)(CI)F" | Out-Null
    if ($LASTEXITCODE) { throw 'Could not restrict signing directory' }
    $bytes = [System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
    $secure = ConvertTo-SecureString -AsPlainText -Force -String ([Convert]::ToBase64String($bytes))
    $secure | ConvertFrom-SecureString | Set-Content -LiteralPath $protected -Encoding ascii
}
$secret = Get-Content -LiteralPath $protected | ConvertTo-SecureString
try {
    $env:ALZ_SIGN_PASSWORD = [System.Net.NetworkCredential]::new('', $secret).Password
    if ($Initialize) {
        & "$env:JAVA_HOME/bin/keytool.exe" -genkeypair -storetype PKCS12 -keystore $key -storepass:env ALZ_SIGN_PASSWORD -alias alzheimer -keyalg RSA -keysize 3072 -validity 12000 -dname "CN=AlzheimerVPN"
        if ($LASTEXITCODE) { throw 'Signing identity generation failed' }
    }
    & "$platform/apksigner.bat" sign --ks $key --ks-key-alias alzheimer --ks-pass env:ALZ_SIGN_PASSWORD --v4-signing-enabled false --out $outputApk $inputApk
    if ($LASTEXITCODE) { throw 'Signing failed' }
} finally {
    $env:ALZ_SIGN_PASSWORD = $null
    $secret.Dispose()
}
& "$platform/apksigner.bat" verify --verbose --print-certs $outputApk
if ($LASTEXITCODE) { throw 'Invalid release signature' }
& "$platform/zipalign.exe" -c -P 16 4 $outputApk
if ($LASTEXITCODE) { throw 'Alignment failed' }
"$((Get-FileHash $outputApk).Hash.ToLowerInvariant())  $(Split-Path $outputApk -Leaf)" | Set-Content "$outputApk.sha256" -Encoding ascii
Write-Output $outputApk
