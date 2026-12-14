"""Verify local runtime selection; call in addition to checking the final app or archive."""
import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from integrity import require, sha
from runtime_privacy import verify_framework


def verify_selection(workspace, packages, products, sdk):
    state = json.loads((packages / "workspace-state.json").read_text())["object"]
    runtime = workspace.resolve().parent / "OtterEmbedded/onnxruntime.xcframework"
    require(not state["dependencies"] and not state.get("prebuilts"),
            "Expected only local workspace overrides")
    artifact, = state["artifacts"]
    require(artifact["source"]["type"] == "local" and artifact["targetName"] == "onnxruntime"
            and Path(artifact["path"]).resolve() == runtime, "Unexpected runtime artifact")
    slice_id = {"macosx": "macos-arm64", "iphoneos": "ios-arm64",
                "iphonesimulator": "ios-arm64-simulator"}[sdk]
    built = products / "onnxruntime.framework"
    expected = runtime / slice_id / built.name
    verify_framework(expected, sdk == "macosx")
    verify_framework(built, sdk == "macosx")
    require(sha(expected / "onnxruntime") == sha(built / "onnxruntime"),
            f"Xcode selected a different runtime: {built}")
    print(f"Verified local {sdk} selection: {sha(built / 'onnxruntime')}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("workspace", type=Path)
    parser.add_argument("packages", type=Path, help="DerivedData SourcePackages directory")
    parser.add_argument("products", type=Path, help="Built products directory before signing")
    parser.add_argument("sdk", choices=("macosx", "iphoneos", "iphonesimulator"))
    args = parser.parse_args()
    verify_selection(args.workspace, args.packages, args.products, args.sdk)
