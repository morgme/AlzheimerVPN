from hashlib import sha256
from pathlib import Path
from shutil import copytree, ignore_patterns
from zipfile import ZipFile

workspace = Path(__file__).resolve().parents[2]
release = workspace / "tools/verified-upstream.apk"
expected = "35a7f15db595db2c4a5adb67a5dfd9f0c5a3a84feb55c53df8feaf57139066a9"
if sha256(release.read_bytes()).hexdigest() != expected:
    raise ValueError("Expected official AmneziaVPN 5.1.1.10 Android 11+ ARM64 APK")

source = workspace / "build-arm64/client/android-build"
target = workspace / "build-arm64/client/android11"
copytree(source, target, dirs_exist_ok=True,
         ignore=ignore_patterns("build", ".gradle", ".kotlin", "*.apk", "*.d"))
for name in ("AmneziaActivity.kt", "LocalVpnStats.kt", "VpnLatency.kt", "SessionPolicy.kt", "FlagLimits.kt"):
    relative = Path("src/org/amnezia/vpn") / name
    (target / relative).write_bytes((Path(__file__).resolve().parents[1] / "client/android" / relative).read_bytes())
manifest = target / "AndroidManifest.xml"
properties = target / "gradle.properties"
settings = properties.read_text(encoding="utf-8")
if "\nqtMinSdkVersion=28\n" not in settings:
    raise ValueError("Check the minimum Android SDK for the ARM64 release")
properties.write_text(settings.replace("\nqtMinSdkVersion=28\n", "\nqtMinSdkVersion=30\n"), encoding="utf-8")
gradle = target / "build.gradle.kts"
script = gradle.read_text(encoding="utf-8")
signing = 'signingConfig = signingConfigs["release"]'
if script.count(signing) != 1:
    raise ValueError("Check release signing before staging for sign-alzheimer.ps1")
gradle.write_text(script.replace(signing, "signingConfig = null"), encoding="utf-8")
text = manifest.read_text(encoding="utf-8")
if 'android:versionCode="2211"' not in text:
    raise ValueError("Build the matching Android release first")
manifest.write_text(text.replace('android:versionCode="2211"', 'android:versionCode="2216"'), encoding="utf-8")
with ZipFile(release) as archive:
    for library in ("libwg-go.so", "libwg.so", "libwg-quick.so"):
        (target / "libs/arm64-v8a" / library).write_bytes(archive.read("lib/arm64-v8a/" + library))
