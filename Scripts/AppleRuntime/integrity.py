"""Verified, local build inputs for the arm64 ONNX Runtime XCFramework."""
import hashlib
import json
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import tarfile
import tempfile

HERE = Path(__file__).resolve().parent
PINS = json.loads((HERE / "inputs.json").read_text())


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(path, algorithm="sha256"):
    digest = hashlib.new(algorithm)
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def check(path, digest):
    require(path.is_file() and not path.is_symlink() and sha(path) == digest,
            f"Missing or mismatched file: {path}")


def obtain(cache, fetch):
    # The cache may contain other builds; only handle explicitly pinned names.
    for name, spec in PINS["inputs"].items():
        path = cache / name
        if fetch and not path.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            url = spec.get("download", spec["url"])
            with tempfile.NamedTemporaryFile(dir=path.parent) as tmp:
                subprocess.run(["curl", "-q", "-fLsS", "--proto", "=https", "--proto-redir",
                                "=https", "--retry", "2", "-o", tmp.name, url], check=True)
                check(Path(tmp.name), spec["sha256"])
                with path.open("xb") as output:
                    shutil.copyfileobj(tmp, output)
        check(path, spec["sha256"])


def native_sources(archive, target):
    prefix = "onnxruntime-" + PINS["inputs"]["ort.tar.gz"]["url"].split("/")[-1] + "/"
    with tarfile.open(archive, "r|gz") as src:
        for item in src:
            if not item.isfile():
                continue
            require(item.name.startswith(prefix), item.name)
            name = item.name[len(prefix):]
            require(not name.startswith("/") and ".." not in PurePosixPath(name).parts, name)
            if "/" in name and not name.startswith((
                    "cmake/", "include/", "tools/", "objectivec/", "onnxruntime/core/",
                    "onnxruntime/lora/", "onnxruntime/contrib_ops/cpu/",
                    "onnxruntime/test/util/include/", "onnxruntime/python/tools/", "onnxruntime/tool/",
                    "onnxruntime/wasm/", ".pipelines/", "docs/PrivacyInfo.xcprivacy")):
                continue
            if name.startswith("cmake/external/git.Win32.2.41.03.patch/") or name.endswith(".onnx"):
                continue
            dest = target / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            with dest.open("xb") as out:
                shutil.copyfileobj(src.extractfile(item), out)
            dest.chmod(0o755 if item.mode & 0o111 else 0o644)
    require((target / "VERSION_NUMBER").read_text().strip() == "1.24.2", "Unexpected runtime version")
