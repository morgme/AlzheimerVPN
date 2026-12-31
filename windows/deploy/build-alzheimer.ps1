param([switch]$Android11, [switch]$RequirePremium, [switch]$Incremental, [int]$Jobs = 6)
$ErrorActionPreference = 'Stop'
$source = Split-Path $PSScriptRoot
$workspace = Split-Path $source
$tools = Join-Path $workspace 'tools'
$build = Join-Path $workspace 'build-arm64'
$qt = "$tools/Qt/6.10.3".Replace('\','/')
$env:JAVA_HOME = (Get-ChildItem "$tools/jdk-17*" -Directory | Select-Object -First 1).FullName
$env:ANDROID_HOME = "$tools/sdk".Replace('\','/')
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:ANDROID_NDK_ROOT = "$env:ANDROID_HOME/ndk/27.2.12479018"
$env:CONAN_HOME = "$tools/conan"
$env:GRADLE_USER_HOME = "$tools/gradle"
$env:PATH = "$tools\py312\Scripts;$env:JAVA_HOME\bin;$workspace\MinGit\cmd;$workspace\MinGit\usr\bin;$env:PATH"
if (!(Test-Path "$source/client/core/repositories/agwProductionPublicKey.h")) {
    throw 'Missing Android AGW public key resource'
}
if ((!$env:PROD_S3_ENDPOINT -or !$env:FALLBACK_S3_ENDPOINT) -and (Test-Path "$tools/verified-upstream.apk")) {
    $lists = & "$tools/py312/Scripts/python.exe" "$PSScriptRoot/android_gateway.py" | ConvertFrom-Json
    if ($LASTEXITCODE) { throw 'Public gateway list validation failed' }
    if (!$env:PROD_S3_ENDPOINT) { $env:PROD_S3_ENDPOINT = $lists.primary }
    if (!$env:FALLBACK_S3_ENDPOINT) { $env:FALLBACK_S3_ENDPOINT = $lists.fallback }
}
$missing = @('PROD_S3_ENDPOINT','FALLBACK_S3_ENDPOINT') |
    Where-Object { [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($_)) }
if ($missing) {
    $message = "Missing Premium V2 discovery settings - $($missing -join ', ')"
    if ($RequirePremium) { throw $message }
    Write-Warning $message
}
$android = "$build/client/android-build"
$platform = "$env:ANDROID_HOME/build-tools/36.0.0"
$apk = "$workspace/AlzheimerVPN-arm64-v8a.apk"
$key = "$tools/alzheimer-debug.jks"
if (!(Test-Path $key)) {
    keytool -genkeypair -keystore $key -storetype JKS -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=AlzheimerVPN Local Test"
    if ($LASTEXITCODE) { throw 'Test key generation failed' }
}
$env:QT_ANDROID_KEYSTORE_PATH = $key
$env:QT_ANDROID_KEYSTORE_ALIAS = 'androiddebugkey'
$env:QT_ANDROID_KEYSTORE_STORE_PASS = 'android'
if (!$Incremental -or !(Test-Path "$build/CMakeCache.txt")) {
cmake -S $source -B $build -G Ninja "-DCMAKE_TOOLCHAIN_FILE=$qt/android_arm64_v8a/lib/cmake/Qt6/qt.toolchain.cmake" `
    "-DQT_HOST_PATH=$qt/mingw_64" "-DANDROID_SDK_ROOT=$env:ANDROID_HOME" "-DANDROID_NDK_ROOT=$env:ANDROID_NDK_ROOT" `
    -DAPP_ANDROID_VERSION_CODE_OFFSET=17 -DANDROID_PLATFORM=android-28 -DANDROID_ABI=arm64-v8a -DQT_ANDROID_ABIS=arm64-v8a -DCMAKE_BUILD_TYPE=Release
if ($LASTEXITCODE) { throw 'CMake configuration failed' }
}
cmake --build $build --parallel $Jobs --target apk
if ($LASTEXITCODE) { throw 'Native build failed' }
if ($Android11) {
    & "$tools/py312/Scripts/python.exe" "$PSScriptRoot/stage_android11.py"
    if ($LASTEXITCODE) { throw 'Android 11+ staging failed' }
    $android = "$build/client/android11"
    $apk = "$workspace/AlzheimerVPN-Android11-arm64-v8a.apk"
    Push-Location $android
    try {
        .\gradlew.bat --max-workers=5 -PqtMinSdkVersion=30 assembleOssRelease
        if ($LASTEXITCODE) { throw 'Android 11+ build failed' }
    } finally {
        Pop-Location
    }
    $unsigned = "$android/build/outputs/apk/oss/release/android11-oss-release-unsigned.apk"
    & "$PSScriptRoot/sign-alzheimer.ps1" -InputApk $unsigned
    if ($LASTEXITCODE) { throw 'Android release signing failed' }
    return
} else {
    Copy-Item -LiteralPath "$android/AmneziaVPN.apk" -Destination $apk
}
& "$platform/apksigner.bat" verify --verbose $apk
if ($LASTEXITCODE) { throw 'APK signature check failed' }
& "$platform/zipalign.exe" -c -P 16 4 $apk
if ($LASTEXITCODE) { throw 'APK alignment check failed' }
& "$platform/aapt.exe" dump badging $apk | Select-String "^(package:|sdkVersion:|targetSdkVersion:|application-label:|native-code:|launchable-activity:)"
$digest = Get-FileHash $apk
"$($digest.Hash.ToLowerInvariant())  $(Split-Path $apk -Leaf)" | Set-Content "$apk.sha256" -Encoding ascii
$digest
