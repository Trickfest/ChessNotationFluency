"""Local-only Apple Silicon rebuild. Operate on a fresh copy, never on an Xcode checkout."""
import argparse
from collections import Counter
import importlib.util
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import zipfile

sys.dont_write_bytecode = True
from integrity import HERE, PINS, require, sha, verify
from runtime_privacy import install_privacy, verify_product

KIT = HERE.parent
APP = "ChessNotationFluency"
FRAMEWORK = "onnxruntime.framework"
DAWN_PATCHES = [
    "dawn_destroy_buffer_on_destructor", "dawn_force_enable_f16_nvidia_vulkan",
    "dawn_binskim", "uniform_and_storage_buffer_16_bit_access", "safari_polyfill",
]
TARGETS = {
    "macosx": ("platform=macOS,arch=arm64", "Release"),
    "iphoneos": ("generic/platform=iOS", "Release-iphoneos"),
    "iphonesimulator": ("generic/platform=iOS Simulator", "Release-iphonesimulator"),
}


def run(*args, cwd=None):
    print("+", *args, flush=True)
    subprocess.run(args, cwd=cwd, check=True)


def prepare(work):
    for name in (APP, "SwiftChessTools", "MaiaEmbedded", "StockfishEmbedded", "onnxruntime"):
        shutil.copytree(KIT / name, work / name)
    run("patch", "-f", "-p1", "-i", work / APP / "Scripts/local-build.patch", cwd=work)
    for path in [*work.glob("*/Package.swift"), *(work / APP).glob("*.xcodeproj/project.pbxproj")]:
        text = path.read_text()
        require("XCRemoteSwiftPackageReference" not in text and "url:" not in text,
                f"External dependency: {path}")

    # In the working copy only: pin FetchContent to local paths. Disable every unused URL,
    # including those not selected for Apple. Re-pin source-only zips after filtering.
    cmake = work / "onnxruntime/cmake"
    deps = cmake / "deps.txt"
    lines = []
    table = {entry["cmake"]: (KIT / name, entry["url"])
             for name, entry in PINS["inputs"].items() if "cmake" in entry}
    for line in deps.read_text().splitlines():
        if line and not line.startswith("#"):
            key, url, digest = line.split(";")
            if key in table:
                local, expected = table.pop(key)
                require(url == expected, f"Unexpected upstream URL: {key}")
                line = f"{key};{local};{sha(local, 'sha1')}"
            else:
                line = f"{key};{work}/unavailable/{key};{digest}"
        lines.append(line)
    require(not table, f"Missing native dependencies: {list(table)}")
    deps.write_text("\n".join(lines) + "\n")
    for name in ("protobuf.zip", "dawn.zip", "spirv-headers.zip"):
        run("unzip", "-q", KIT / "downloads" / name, "-d", work / "vendor")
    dawn, = (work / "vendor").glob("dawn-*")
    for name in DAWN_PATCHES:
        run("patch", "-f", "--binary", "--ignore-whitespace", "-p1", "-i",
            cmake / "patches/dawn" / (name + ".patch"), cwd=dawn)
    # npm ci still verifies the upstream lockfile SHA-512s.
    for name in ("minimist.tgz", "wgsl-template.tgz"):
        run("npm", "cache", "add", KIT / "downloads" / name, cwd=work)


def compile_target(src, build, target, jobs, *options):
    run("cmake", "-S", src, "-B", build, "-G", "Ninja",
        "-DCMAKE_MAKE_PROGRAM=" + shutil.which("ninja"),
        "-DCMAKE_BUILD_TYPE=Release", "-DCMAKE_OSX_ARCHITECTURES=arm64", *options)
    run("ninja", "-C", build, "-j", str(jobs), "--quiet", target)


def runtime(work, sdk, jobs):
    cmake = work / "onnxruntime/cmake"
    if sdk == "macosx":
        dawn, = (work / "vendor").glob("dawn-*")
        spirv, = (work / "vendor").glob("SPIRV-Headers-*")
        options = [
            "-Donnxruntime_USE_KLEIDIAI=ON", "-Donnxruntime_USE_WEBGPU=ON",
            "-Donnxruntime_BUILD_WEBGPU_EP_STATIC_LIB=ON",
            f"-Donnxruntime_CUSTOM_DAWN_SRC_PATH:PATH={dawn}", f"-DDAWN_SPIRV_HEADERS_DIR={spirv}",
            "-DDAWN_JINJA2_DIR:PATH=", "-DDAWN_MARKUPSAFE_DIR:PATH=", "-DDAWN_ENABLE_VULKAN=OFF",
            "-DTINT_BUILD_SPV_WRITER=OFF", "-Donnxruntime_WGSL_TEMPLATE:STRING=static",
        ]
    else:
        options = [
            "-DCMAKE_SYSTEM_NAME=iOS", f"-DPLATFORM_NAME={sdk}",
            f"-DCMAKE_TOOLCHAIN_FILE={cmake}/onnxruntime_ios.toolchain.cmake",
            "-Donnxruntime_BUILD_APPLE_FRAMEWORK=ON", "-Donnxruntime_USE_XNNPACK=ON",
            "-Donnxruntime_USE_KLEIDIAI=OFF",
        ]
    compile_target(cmake, work / sdk, "onnxruntime", jobs, f"-DCMAKE_OSX_SYSROOT={sdk}",
                   "-DCMAKE_OSX_DEPLOYMENT_TARGET=26.0", "-DCMAKE_DISABLE_FIND_PACKAGE_Git=ON",
                   f"-DONNX_CUSTOM_PROTOC_EXECUTABLE={work}/compiler/protoc",
                   "-Donnxruntime_BUILD_UNIT_TESTS=OFF", "-Donnxruntime_BUILD_SHARED_LIB=ON",
                   "-Donnxruntime_DISABLE_RTTI=OFF", "-Donnxruntime_DISABLE_EXCEPTIONS=OFF",
                   "-Donnxruntime_USE_COREML=ON", "-DFETCHCONTENT_TRY_FIND_PACKAGE_MODE=NEVER",
                   "-DFETCHCONTENT_UPDATES_DISCONNECTED=ON", "-DCMAKE_COMPILE_WARNING_AS_ERROR=OFF",
                   "-Donnxruntime_USE_FULL_PROTOBUF=OFF", f"-DPython3_EXECUTABLE={sys.executable}",
                   f"-DPython_EXECUTABLE={sys.executable}", *options)


def static_runtime(build, output):
    # Under Ninja, upstream's "ar -x" overwrites identically named objects from
    # different directories. Keep Microsoft's prelink order (internal objects,
    # external archives), using the original paths after checking every member.
    libs = build / "static_libraries"
    objects = []
    for folder in sorted((libs / "temp").iterdir()):
        archive = build / f"lib{folder.name}.a"
        members = subprocess.check_output(["/usr/bin/ar", "-t", archive], text=True).splitlines()
        paths = sorted((build / "CMakeFiles" / (folder.name + ".dir")).rglob("*.o"))
        require(paths and Counter(p.name for p in paths) == Counter(m for m in members if m.endswith(".o")),
                f"Object list mismatch: {archive}")
        objects.extend(paths)
    require(objects, "Missing internal object files")
    print(f"Prelinking {len(objects)} verified objects for {build.name}", flush=True)
    filelist = build / "apple-objects.list"
    filelist.write_text("".join(f"{path}\n" for path in objects))
    combined = build / "complete.o"
    run("/usr/bin/ld", "-r", "-o", combined, "-filelist", filelist, *sorted(libs.glob("*.a")))
    run("/usr/bin/libtool", "-static", "-o", output, combined)
    missing = subprocess.check_output(["nm", "-u", output], text=True)
    require("__ZN11onnxruntime" not in missing, f"Unresolved ONNX Runtime symbols: {output}")


def assemble_runtime(work):
    # Use the original Maia packaging routine with our own newly compiled Mac library.
    script = work / "MaiaEmbedded/Scripts/provision-onnx-runtime.py"
    spec = importlib.util.spec_from_file_location("apple_artifact", script)
    helper = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(helper)
    output = work / "MaiaEmbedded/onnxruntime.xcframework"
    output.mkdir()
    includes = work / "onnxruntime/include/onnxruntime/core"
    # The source tarball normalizes timestamps to the Unix epoch, before ZIP's 1980 minimum.
    with zipfile.ZipFile(work / "native-mac.zip", "x", strict_timestamps=False) as local:
        local.write(work / "macosx/libonnxruntime.dylib", helper.MAC_LIBRARY)
        for header in [*(includes / "session").glob("onnxruntime_*.h"),
                       includes / "providers/cpu/cpu_provider_factory.h",
                       includes / "framework/provider_options.h"]:
            local.write(header, helper.NUGET_HEADERS + header.name)
    with zipfile.ZipFile(work / "native-mac.zip") as local:
        libraries = [helper.prepare_macos_slice(local, output)]
    mac = output / "macos-arm64" / FRAMEWORK
    metadata = mac / "Resources/Info.plist"
    info = plistlib.loads(metadata.read_bytes())
    info["LSMinimumSystemVersion"] = "26.0"
    metadata.write_bytes(plistlib.dumps(info))
    install_privacy(mac, work / "macosx")
    run("codesign", "--force", "--sign", "-", "--timestamp=none", mac)
    run("codesign", "--verify", "--strict", mac)
    for sdk in ("iphoneos", "iphonesimulator"):
        folder, = (work / sdk).glob("**/static_framework/onnxruntime.framework")
        ident = "ios-arm64" + ("-simulator" if sdk == "iphonesimulator" else "")
        target = output / ident / FRAMEWORK
        shutil.copytree(folder, target, ignore=shutil.ignore_patterns("onnxruntime"))
        static_runtime(work / sdk, target / "onnxruntime")
        install_privacy(target, work / sdk)
        entry = dict(BinaryPath=f"{FRAMEWORK}/onnxruntime", LibraryIdentifier=ident,
                     LibraryPath=FRAMEWORK, SupportedArchitectures=["arm64"], SupportedPlatform="ios")
        if sdk == "iphonesimulator":
            entry["SupportedPlatformVariant"] = "simulator"
        libraries.append(entry)
    (output / "Info.plist").write_bytes(plistlib.dumps(dict(
        AvailableLibraries=libraries, CFBundlePackageType="XFWK", XCFrameworkFormatVersion="1.0")))
    for name in ("LICENSE", "ThirdPartyNotices.txt"):
        shutil.copyfile(KIT / "reference" / name, output / name)


def app(work, sdk):
    destination, configuration = TARGETS[sdk]
    dd = work / ("app-" + sdk)
    run("xcodebuild", "-workspace", work / APP / f"{APP}.xcworkspace", "-scheme", APP,
        "-configuration", "Release", "-destination", destination, "-derivedDataPath", dd,
        "-clonedSourcePackagesDirPath", dd / "SourcePackages", "-skipPackageUpdates",
        "-disablePackageRepositoryCache", "-quiet", "CODE_SIGNING_ALLOWED=NO", "ARCHS=arm64", "build")
    bundle = dd / "Build/Products" / configuration / f"{APP}.app"
    run("bash", work / APP / "Scripts/verify-play-bundle.sh", bundle)
    verify_product(bundle)
    root = bundle / "Contents" if sdk == "macosx" else bundle
    info = plistlib.loads((root / "Info.plist").read_bytes())
    require(info["CFBundleShortVersionString"] == PINS["version"]
            and info["CFBundleVersion"] == PINS["build"], "Wrong product identity")
    state = json.loads((dd / "SourcePackages/workspace-state.json").read_text())["object"]
    require(all(d["packageRef"]["kind"] == "fileSystem" for d in state["dependencies"])
            and all(a["source"]["type"] == "local" for a in state["artifacts"])
            and not state.get("prebuilts"), "Unexpected remote package or prebuilt")
    ident = {"macosx": "macos-arm64", "iphoneos": "ios-arm64",
             "iphonesimulator": "ios-arm64-simulator"}[sdk]
    source = work / "MaiaEmbedded/onnxruntime.xcframework" / ident / FRAMEWORK / "onnxruntime"
    selected = bundle.parent / FRAMEWORK / "onnxruntime"
    require(sha(selected) == sha(source), f"Xcode selected a different {sdk} runtime")
    print(f"Verified local {sdk} runtime and {PINS['version']} ({PINS['build']})", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=("verify", "native", "apps"))
    parser.add_argument("work", nargs="?", type=Path)
    parser.add_argument("-j", type=int, default=8)
    args = parser.parse_args()
    verify(KIT)
    if args.step == "verify":
        return
    require(args.work and args.j > 0, "Supply a work directory and a positive job count")
    work = args.work.resolve()
    require(not work.is_relative_to(KIT) and not any(c in str(work) + str(KIT) for c in " ;\n"),
            "Use paths outside the archive without spaces or semicolons")
    os.environ.update(GIT_ALLOW_PROTOCOL="file", GIT_NO_LAZY_FETCH="1")
    digest = sha(KIT / "SHA256SUMS")
    stamp = work / "native.sha256"
    if args.step == "apps":
        require(stamp.read_text() == digest, "Rebuild native libraries for this kit first")
        for sdk in TARGETS:
            app(work, sdk)
        return

    work.mkdir(mode=0o700, parents=True, exist_ok=False)
    os.environ.update(npm_config_cache=str(work / "npm-cache"), npm_config_userconfig="/dev/null",
                      npm_config_offline="true", npm_config_audit="false", npm_config_fund="false",
                      npm_config_update_notifier="false", npm_config_ignore_scripts="true",
                      PYTHONDONTWRITEBYTECODE="1")
    os.environ["PATH"] = str(Path(sys.executable).parent) + os.pathsep + os.environ["PATH"]
    prepare(work)
    compile_target(work / "vendor/protobuf-21.12", work / "compiler", "protoc", args.j,
                   "-Dprotobuf_BUILD_TESTS=OFF", "-Dprotobuf_BUILD_EXAMPLES=OFF",
                   "-Dprotobuf_WITH_ZLIB=OFF", "-Dprotobuf_INSTALL=OFF")
    for sdk in TARGETS:
        runtime(work, sdk, args.j)
    assemble_runtime(work)
    stamp.write_text(digest)


if __name__ == "__main__":
    main()
