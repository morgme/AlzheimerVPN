from hashlib import sha256
from pathlib import Path
from urllib.parse import urlsplit
from zipfile import ZipFile
import json

release = Path(__file__).resolve().parents[2] / "tools/verified-upstream.apk"
expected = "35a7f15db595db2c4a5adb67a5dfd9f0c5a3a84feb55c53df8feaf57139066a9"
if sha256(release.read_bytes()).hexdigest() != expected:
    raise ValueError("Unexpected AmneziaVPN release")

public_lists = {
    "c4d9ea102ddefc471c6bd4586426e270e0e95ad523de207e66d9c0bfda489103": ("primary", 4),
    "629430de5ad01e81a6f7d12623f41448e05668929b1e31884401bc0dfdfa81c5": ("fallback", 3),
}
with ZipFile(release) as apk:
    binary = apk.read("lib/arm64-v8a/libAmneziaVPN_arm64-v8a.so")

result = {}
for value in binary.split(bytes(1)):
    if not value.startswith(b"https://"):
        continue
    record = public_lists.get(sha256(value).hexdigest())
    if record is None:
        continue
    name, count = record
    addresses = value.decode("ascii").split(", ")
    if len(set(addresses)) != count or len(addresses) != count:
        raise ValueError("Unexpected discovery list")
    for address in addresses:
        url = urlsplit(address)
        if url.scheme != "https" or not url.hostname or url.username or url.password or url.query or url.fragment:
            raise ValueError("Expected public HTTPS resources")
    result[name] = ", ".join(addresses)
if len(result) != 2:
    raise ValueError("Missing public gateway discovery lists")
print(json.dumps(result))
