param([int]$Jobs=8,[switch]$Incremental,[switch]$SkipMsi)
$ErrorActionPreference='Stop'
$src=(Resolve-Path "$PSScriptRoot/..").Path.Replace('\','/')
$space=Split-Path $src
$tools="$space/tools".Replace('\','/')
$qt="$tools/Qt/6.10.3/msvc2022_64"
$build="$space/build-win64".Replace('\','/')
$stage="$space/windows-stage".Replace('\','/')
$env:CONAN_HOME="$tools/conan-pc"
$vswhere="${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs=& $vswhere -latest -products '*' -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Visual Studio Build Tools 2022 required' }
$vc="$vs\VC\Auxiliary\Build\vcvars64.bat"
Push-Location (Split-Path $vc)
try {
    $environment = cmd.exe /d /c "call vcvars64.bat >nul && set"
    if ($LASTEXITCODE) { throw 'Could not initialize MSVC' }
    foreach ($line in $environment) {
        if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1],$Matches[2],'Process') }
    }
} finally { Pop-Location }
$env:Path="$tools/py312/Scripts;$qt/bin;$space/MinGit/cmd;$space/MinGit/usr/bin;$env:Path"
Set-Location $src
if (!$env:PROD_S3_ENDPOINT -or !$env:FALLBACK_S3_ENDPOINT) {
    $lists=& "$tools/py312/Scripts/python.exe" "$PSScriptRoot/android_gateway.py" | ConvertFrom-Json
    if ($LASTEXITCODE) {throw 'Public gateway list verification failed'}
    $env:PROD_S3_ENDPOINT=$lists.primary
    $env:FALLBACK_S3_ENDPOINT=$lists.fallback
}
if (!$Incremental -or !(Test-Path "$build/CMakeCache.txt")) {
    conan profile detect --force
    if ($LASTEXITCODE) {throw 'MSVC detection failed'}
    conan remote add amnezia https://artifactory.amnezia.org/artifactory/api/conan/client-prebuilts --force
    if ($LASTEXITCODE) {throw 'Conan remote setup failed'}
    cmake -S $src -B $build -G Ninja "-DCMAKE_PREFIX_PATH=$qt" -DCMAKE_BUILD_TYPE=Release "-DALZ_WINDOWS_LOCK=$src/deploy/windows.lock" "-DCMAKE_INSTALL_PREFIX=$stage" -DCMAKE_CXX_FLAGS="/DWIN32 /D_WINDOWS /EHsc /utf-8"
    if ($LASTEXITCODE) { throw 'Windows configuration failed' }
}
cmake --build $build --parallel $Jobs
if ($LASTEXITCODE) { throw 'Windows build failed' }
cmake --install $build --config Release
if ($LASTEXITCODE) { throw 'Windows deployment failed' }
Copy-Item "$src/LICENSE" "$stage/LICENSE.txt"
if (!$SkipMsi) {
    & "$tools/py312/Scripts/python.exe" "$PSScriptRoot/windows_msi.py" $stage
    if ($LASTEXITCODE) {throw 'MSI packaging failed'}
}
