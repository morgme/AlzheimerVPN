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
manifest = target / "AndroidManifest.xml"
text = manifest.read_text(encoding="utf-8")
if 'android:versionCode="2211"' not in text:
    raise ValueError("Build the matching Android release first")
manifest.write_text(text.replace('android:versionCode="2211"', 'android:versionCode="2212"'), encoding="utf-8")
with ZipFile(release) as archive:
    for library in ("libwg-go.so", "libwg.so", "libwg-quick.so"):
        (target / "libs/arm64-v8a" / library).write_bytes(archive.read("lib/arm64-v8a/" + library))
