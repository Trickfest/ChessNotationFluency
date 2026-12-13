"""Assemble one local, versioned source archive. Never build or publish from this process."""
import argparse
import gzip
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import sys
import tarfile
import tempfile
import zipfile

sys.dont_write_bytecode = True
from integrity import HERE, NAME, PINS, check, files, manifest, require, sha, verify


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
                    "onnxruntime/lora/", "onnxruntime/contrib_ops/cpu/", "onnxruntime/contrib_ops/webgpu/",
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


def copy_dependency(src, dest):
    # Keep pristine mirror inputs unless they would include extraneous binary fixtures.
    if src.name not in {"onnx.zip", "flatbuffers.zip", "protobuf.zip", "dawn.zip",
                        "date.zip", "safeint.zip"}:
        shutil.copyfile(src, dest)
        return
    with zipfile.ZipFile(src) as original, zipfile.ZipFile(dest, "x") as output:
        for item in original.infolist():
            if not item.filename.lower().endswith((".jar", ".onnx", ".pb", ".bin", ".zip", ".tar.gz")):
                output.writestr(item, original.read(item))


def copy_credits(kit):
    credits = kit / "reference"
    with zipfile.ZipFile(kit / "downloads/eigen-alt.zip") as archive:
        for name in ("COPYING.MPL2", "COPYING.README", "COPYING.BSD", "COPYING.APACHE", "COPYING.MINPACK"):
            path, = [p for p in archive.namelist() if p.count("/") == 1 and p.endswith("/" + name)]
            (credits / ("Eigen-" + name)).write_bytes(archive.read(path))
    text = (credits / "ThirdPartyNotices.txt").read_text()
    title = "Boost Software License - Version 1.0 - August 17th, 2003"
    boost = text[text.index(title):].split("\n_____", 1)[0].strip()
    require(boost.endswith("DEALINGS IN THE SOFTWARE."), "Review Boost notice")
    (credits / "Boost-LICENSE.txt").write_text(boost + "\n")


def collect(stage, cache, reference, kit):
    check(stage / "SHA256SUMS", PINS["stageSHA256"])
    verify(stage)
    inventory = (stage / "INVENTORY.txt").read_text().splitlines()
    for name, revision in PINS["revisions"].items():
        require(f"{name} {revision}" in inventory, f"Different revision: {name}")
        shutil.copytree(stage / name, kit / name)
    app = kit / "ChessNotationFluency"
    project = (app / "ChessNotationFluency.xcodeproj/project.pbxproj").read_text()
    for setting, expected in (("CURRENT_PROJECT_VERSION", PINS["build"]),
                              ("MARKETING_VERSION", PINS["version"])):
        values = {line.split(" = ")[1].rstrip(";") for line in project.splitlines()
                  if line.strip().startswith(setting + " = ")}
        require(values == {expected}, f"Inconsistent app identity: {setting}")
    tag = f"v{PINS['version']}-b{PINS['build']}"
    view = (app / "ChessNotationFluencyApp/LicenseNoticesView.swift").read_text()
    require(f'publishedSourceTag: String? = "{tag}"' in view, "Check the in-app source link")
    shutil.copyfile(stage / "maia3-79m.pt", kit / "maia3-79m.pt")
    for name in ("model-card.md", "networks.md", "networks.LICENSE"):
        shutil.copyfile(cache / name, kit / name)
    receipt = "maia-runtime-receipt.json"
    check(reference / receipt, PINS["referenceSHA256"])
    notices = kit / "ChessNotationFluency/ChessNotationFluencyApp/Notices"
    (kit / "reference").mkdir()
    for name, notice in [("LICENSE", "MIT"), ("ThirdPartyNotices.txt", "Notices")]:
        require((reference / name).read_text() == (notices / f"CNF-ONNXRuntime-{notice}.txt").read_text(),
                f"Unexpected package notice: {name}")
        shutil.copyfile(reference / name, kit / "reference" / name)
    shutil.copyfile(reference / receipt, kit / "reference" / receipt)
    native_sources(cache / "ort.tar.gz", kit / "onnxruntime")
    (kit / "downloads").mkdir()
    for path in PINS["inputs"]:
        if path.startswith("downloads/"):
            copy_dependency(cache / path, kit / path)
    copy_credits(kit)
    (kit / "SourceKit").mkdir()
    for name in ("assemble.py", "integrity.py", "inputs.json", "tools.txt", "converter.txt",
                 "build.py", "runtime_privacy.py", "export.py", "README.md"):
        shutil.copyfile(HERE / name, kit / "SourceKit" / name)
    title, guide = (HERE / "README.md").read_text().split("\n", 1)
    revision = PINS["revisions"]["ChessNotationFluency"]
    (kit / "README.md").write_text(
        f"{title}\n\n**Build:** `{tag}` · **App revision:** `{revision}`\n{guide}"
    )
    (kit / "SHA256SUMS").write_text(manifest(kit))


def package(kit, dest):
    # Normalize owner, modes and timestamps and suppress host extended attributes.
    with dest.open("xb") as raw, gzip.GzipFile(filename="", fileobj=raw, mode="wb", mtime=0,
                                               compresslevel=3) as stream:
        with tarfile.open(mode="w|", fileobj=stream) as archive:
            for path in [*files(kit), kit / "SHA256SUMS"]:
                entry = tarfile.TarInfo(f"{NAME}/{path.relative_to(kit)}")
                entry.mode = 0o755 if path.stat().st_mode & 0o111 else 0o644
                entry.size = path.stat().st_size
                with path.open("rb") as src:
                    archive.addfile(entry, src)
    dest.with_suffix(".gz.sha256").write_text(f"{sha(dest)}  {dest.name}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("stage", "cache", "reference", "output"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--fetch", action="store_true", help="Fetch missing pinned upstream files only")
    args = parser.parse_args()
    args.output.mkdir(mode=0o700, parents=True, exist_ok=False)
    obtain(args.cache, args.fetch)
    with tempfile.TemporaryDirectory(dir=args.output) as temp:
        kit = Path(temp) / "stage"
        kit.mkdir()
        collect(args.stage, args.cache, args.reference, kit)
        archive = Path(temp) / (NAME + ".tar.gz")
        package(kit, archive)
        for item in (archive, archive.with_suffix(".gz.sha256")):
            item.rename(args.output / item.name)
    print(args.output / archive.name)


if __name__ == "__main__":
    main()
