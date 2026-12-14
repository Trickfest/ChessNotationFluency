"""Privacy resources for the pinned, source-built ONNX Runtime, not vendor binaries."""
import plistlib
from pathlib import Path
import shutil
import sys

sys.dont_write_bytecode = True
from integrity import PINS, check, require

MANIFEST = "PrivacyInfo.xcprivacy"
ABSEIL_DIGEST = "f232217ae9edf2ab6a541a28eff50cfe05303c2b4756fff95cca72eccbc3b898"
# Review these disclosures when changing any of the three linked inputs.
REVIEWED = {
    "ort.tar.gz": "effd7da5ab292b18618e2d0675daba14dceef62d04ab3d7adf1c0ffb8a4eeb01",
    "downloads/abseil_cpp.zip": "b2bdcf6682d8cb53df365bcc5d6c318a22e55821d9978a10fdb61404c026daff",
    "downloads/protobuf.zip": "6a31b662deaeb0ac35e6287bda2f3369b19836e6c9f8828d4da444346f420298",
}
# CNF's declaration for the C++ Lite target, not an upstream file from v21.12.
NO_DATA = dict(NSPrivacyTracking=False, NSPrivacyTrackingDomains=[],
               NSPrivacyCollectedDataTypes=[], NSPrivacyAccessedAPITypes=[])
# ONNX Runtime's POSIX helpers check file type/length of the in-bundle model.
RUNTIME = {**NO_DATA, "NSPrivacyAccessedAPITypes": [
    dict(NSPrivacyAccessedAPIType="NSPrivacyAccessedAPICategoryFileTimestamp",
         NSPrivacyAccessedAPITypeReasons=["C617.1"])
]}


def resource_root(framework, mac):
    return framework / "Versions/A/Resources" if mac else framework


def component(root, name, mac):
    bundle = root / f"{name}_Privacy.bundle"
    metadata = bundle / "Contents" if mac else bundle
    resources = metadata / "Resources" if mac else metadata
    return metadata / "Info.plist", resources / MANIFEST


def install_privacy(framework, build):
    for name, digest in REVIEWED.items():
        require(PINS["inputs"][name]["sha256"] == digest, f"Review SDK privacy for {name}")
    deps = build / "_deps"
    upstream = deps / "abseil_cpp-src" / MANIFEST
    check(upstream, ABSEIL_DIGEST)
    protobuf = deps / "protobuf-build"
    require({p.name for p in protobuf.glob("libprotobuf*.a")} == {"libprotobuf-lite.a"}
            and not (deps / "protobuf-src" / MANIFEST).exists(), "Recheck Protobuf Lite privacy")
    mac = build.name == "macosx"
    root = resource_root(framework, mac)
    require(not any(root.rglob("*.xcprivacy")), f"Unexpected upstream manifest in {root}")
    (root / MANIFEST).write_bytes(plistlib.dumps(RUNTIME))
    for name in ("Abseil", "Protobuf"):
        info, declaration = component(root, name, mac)
        declaration.parent.mkdir(parents=True)
        info.write_bytes(plistlib.dumps(dict(
            CFBundleIdentifier=f"com.trickfest.cnf.privacy.{name.lower()}",
            CFBundleName=f"{name}_Privacy", CFBundlePackageType="BNDL", CFBundleVersion="1")))
        if name == "Abseil":
            shutil.copyfile(upstream, declaration)
        else:
            declaration.write_bytes(plistlib.dumps(NO_DATA))
    verify_framework(framework, mac)


def verify_framework(framework, mac):
    root = resource_root(framework, mac)
    expected = {root / MANIFEST: RUNTIME}
    for name in ("Abseil", "Protobuf"):
        info, declaration = component(root, name, mac)
        metadata = plistlib.loads(info.read_bytes())
        require(metadata.get("CFBundlePackageType") == "BNDL"
                and metadata.get("CFBundleIdentifier") == f"com.trickfest.cnf.privacy.{name.lower()}"
                and "CFBundleExecutable" not in metadata, f"Unexpected resource bundle: {info}")
        expected[declaration] = NO_DATA
    require(set(framework.rglob("*.xcprivacy")) == expected.keys(),
            f"Unexpected framework manifest inventory: {framework}")
    for path, declaration in expected.items():
        require(not path.is_symlink() and plistlib.dumps(plistlib.loads(path.read_bytes()))
                == plistlib.dumps(declaration), f"Incorrect SDK privacy declaration: {path}")
    print(f"Verified ONNX Runtime, Abseil and Protobuf privacy resources: {framework}", flush=True)


def verify_product(app):
    mac = (app / "Contents/MacOS").is_dir()
    root = app / "Contents" if mac else app
    app_resources = root / "Resources" if mac else root
    require((app_resources / MANIFEST).is_file(), f"Missing app privacy manifest: {app}")
    verify_framework(root / "Frameworks/onnxruntime.framework", mac)


if __name__ == "__main__":
    require(len(sys.argv) > 1, "Supply one or more .app bundle paths")
    for argument in sys.argv[1:]:
        verify_product(Path(argument))
