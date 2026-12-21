"""Stage a separate Xcode workspace with exact package sources and a locally built runtime."""
import argparse
import io
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import xml.etree.ElementTree as ET

sys.dont_write_bytecode = True
from integrity import HERE, check, require
from runtime_privacy import verify_framework

APP = HERE.parents[1]
TOOLS = APP.parent / "SwiftChessTools"
SCT_REVISION = "c5c6e40c4926635ca41897a0e373485dda4bd0bc"
ENGINES = {
    "OtterEmbedded": ("1.0.0", "fe922c6404aff1ee8f505866527f2899e0273e56"),
    "ArasanEmbedded": ("1.8.1", "e6c8b3d915a3ab51834091adb195449fe6439b74"),
}
SLICES = ("macos-arm64", "ios-arm64", "ios-arm64-simulator")


def check_revisions():
    for workspace in [APP / "ChessNotationFluency.xcworkspace",
                      APP / "ChessNotationFluency.xcodeproj/project.xcworkspace",
                      APP / "PlayAndRecord.xcodeproj/project.xcworkspace"]:
        lock = workspace / "xcshareddata/swiftpm/Package.resolved"
        pins = json.loads(lock.read_text())["pins"]
        require(len(pins) == len(ENGINES) and
                {p["location"]: (p["state"]["version"], p["state"]["revision"]) for p in pins}
                == {f"https://github.com/Trickfest/{k}.git": v for k, v in ENGINES.items()},
                f"Review engine pins: {lock}")
    # The sibling override is not in Package.resolved. Check its actual build inputs.
    scope = ["Package.swift", "Sources", "LICENSE", "NOTICE.md"]
    subprocess.run(["git", "-C", TOOLS, "diff", "--quiet", SCT_REVISION, "--", *scope], check=True)
    require(not subprocess.check_output(["git", "-C", TOOLS, "ls-files", "--others", "--exclude-standard", "--", *scope]),
            "Unexpected SwiftChessTools sources")


def expand(source, revision, output):
    # Extract the pinned commit, never copy an editable or dirty working tree.
    data = subprocess.check_output(["git", "-C", source, "archive", "--format=tar", revision])
    with tarfile.open(fileobj=io.BytesIO(data)) as archive:
        archive.extractall(output, filter="data")


def use_local_runtime(otter, runtime):
    manifest = otter / "Package.swift"
    check(manifest, "27bf13152c263ec62e668b9b6f059dfd580ede4d1a756270d9b337090bef7cc0")
    text = manifest.read_text()
    start = text.index("url:", text.index(".binaryTarget("))
    end = text.index("\n", text.index("checksum:", start))
    manifest.write_text(text[:start] + 'path: "onnxruntime.xcframework"' + text[end:])
    receipt = json.loads((runtime.parent / "runtime.json").read_text())
    check(HERE / "inputs.json", receipt["inputs"])
    copied = otter / "onnxruntime.xcframework"
    shutil.copytree(runtime, copied, symlinks=True)
    for name in SLICES:
        framework = copied / name / "onnxruntime.framework"
        verify_framework(framework, name.startswith("macos"))
        check(framework / ("Versions/A/onnxruntime" if name.startswith("macos") else "onnxruntime"),
              receipt["slices"][f"{name}/onnxruntime.framework/onnxruntime"])
    notices = APP / "ChessNotationFluencyApp/Notices"
    for name, notice in [("LICENSE", "MIT"), ("ThirdPartyNotices.txt", "Notices")]:
        bundled = notices / f"CNF-ONNXRuntime-{notice}.txt"
        require((copied / name).read_text().split() == bundled.read_text().split(),
                f"Unexpected runtime notice: {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runtime", type=Path, help="Source-built onnxruntime.xcframework")
    parser.add_argument("work", type=Path, help="New staging directory")
    parser.add_argument("--checkouts", type=Path, required=True, help="Resolved package Git checkouts")
    args = parser.parse_args()
    work = args.work.resolve()
    check_revisions()
    work.mkdir(mode=0o700, parents=True, exist_ok=False)
    for name, (_, revision) in ENGINES.items():
        expand(args.checkouts / name, revision, work / name)
    use_local_runtime(work / "OtterEmbedded", args.runtime.resolve())
    workspace = work / "Native.xcworkspace"
    workspace.mkdir()
    xml = ET.Element("Workspace", version="1.0")
    for path in (APP / "ChessNotationFluency.xcodeproj", APP / "PlayAndRecord.xcodeproj",
                 TOOLS, work / "OtterEmbedded", work / "ArasanEmbedded"):
        ET.SubElement(xml, "FileRef", location="absolute:" + str(path))
    ET.ElementTree(xml).write(workspace / "contents.xcworkspacedata", encoding="UTF-8", xml_declaration=True)
    print("Local runtime workspace:", workspace)


if __name__ == "__main__":
    main()
