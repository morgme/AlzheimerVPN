param([string]$Reference)
$ErrorActionPreference='Stop'
$root=(Resolve-Path "$PSScriptRoot/../..").Path
$tools=(Resolve-Path "$root/../tools").Path
$java=Get-ChildItem "$tools/jdk-*/bin/java.exe" | Select-Object -First 1 -ExpandProperty FullName
if (!$java) { throw 'Missing JDK in sibling tools directory' }
$work=Join-Path $tools 'flag-check'
Push-Location $root
try {
New-Item -Type Directory -Force $work | Out-Null
$files=Get-ChildItem "$tools/gradle/caches/modules-2/files-2.1" -Recurse -Include 'kotlin-compiler-embeddable-2.1.0.jar','trove4j*.jar','kotlin-stdlib-2.1.0.jar','kotlinx-coroutines-core-jvm-1.8.1.jar','annotations-13.0.jar','kotlin-script-runtime-2.1.0.jar','kotlin-reflect-*.jar'
$cp=$files.FullName -join ';'
& $java -cp $cp org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -no-reflect -cp $cp -d "$work/test.jar" client/android/src/org/amnezia/vpn/FlagLimits.kt tests/flag_import/Check.kt client/android/src/org/amnezia/vpn/SessionPolicy.kt tests/session_policy/SessionCheck.kt
if($LASTEXITCODE){throw 'kotlinc'}
& $java -cp "$work/test.jar;$cp" org.amnezia.vpn.SessionCheckKt
if($LASTEXITCODE){throw "Session policy failed"}
$dims=@(-1,0,1,96,128,3999,4000,4001,6000,16384,16385,2147483647)
$cases=foreach($n in -1,0,1,65536,16777215,16777216,16777217,2147483647){foreach($w in $dims){foreach($h in $dims){"$n $w $h"}}}
$cases | Set-Content "$work/cases" -Encoding ascii
$expected=foreach($line in $cases){$n,$w,$h=[long[]]$line.Split(' '); [int]($n -gt 0 -and $n -le 16777216 -and $w -gt 0 -and $h -gt 0 -and $w -le 16384 -and $h -le 16384 -and $w*$h -le 24000000)}
if($Reference){
    $oracle=Get-Content -LiteralPath $Reference
    if (($expected -join '') -ne ($oracle -join '')) {throw 'SPARK reference mismatch'}
    'SPARK OK 1152'
}
$kt=& $java -cp "$work/test.jar;$cp" org.amnezia.vpn.CheckKt "$work/cases"
if($LASTEXITCODE -or ($kt -join '') -ne ($expected -join '')){throw 'Kotlin failed'}
"Kotlin OK $($kt.Count)"
$vs=& "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products '*' -version '[17.0,18.0)' -property installationPath
$vc="$vs\VC\Auxiliary\Build\vcvars64.bat"
cmd.exe /d /c "call `"$vc`" >nul && cl /nologo /std:c++17 /EHsc /Fe:`"$work/check.exe`" /Fo:`"$work/check.obj`" tests/flag_import/check.cpp"
if($LASTEXITCODE){throw 'cl'}
$cpp=& "$work/check.exe" "$work/cases"
if($LASTEXITCODE -or ($cpp -join '') -ne ($expected -join '')){throw 'C++ failed'}
"C++ OK $($cpp.Count)"
} finally { Pop-Location }
