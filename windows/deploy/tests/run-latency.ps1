$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Force ../qt-check | Out-Null
$java=(Get-ChildItem ../tools/jdk-17* -Directory)[0].FullName + '/bin/java.exe'
$lib=(Get-ChildItem ../tools/gradle/wrapper/dists -Recurse -Filter kotlin-compiler-embeddable-1.9.24.jar)[0].DirectoryName
$coroutines=(Get-ChildItem ../tools/gradle/caches/modules-2/files-2.1/org.jetbrains.kotlinx/kotlinx-coroutines-core-jvm -Recurse -Filter kotlinx-coroutines-core-jvm-1.8.1.jar)[0].FullName
$classpath="$lib/kotlin-stdlib-1.9.24.jar;$coroutines"
& $java -cp "$lib/*" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -no-reflect -classpath $classpath -d ../qt-check/latency.jar deploy/tests/latency client/android/src/org/amnezia/vpn/VpnLatency.kt
if ($LASTEXITCODE) {throw 'Test build failed'}
& $java -cp "../qt-check/latency.jar;$classpath" org.amnezia.vpn.TestKt
if ($LASTEXITCODE) {throw 'Latency tests failed'}
