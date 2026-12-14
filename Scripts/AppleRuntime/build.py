"""Build an arm64, CPU-only ONNX Runtime XCFramework for OtterEmbedded."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
from integrity import HERE, PINS, native_sources, obtain, require, sha
from runtime_privacy import install_privacy

FRAMEWORK = "onnxruntime.framework"
TARGETS = ("macosx", "iphoneos", "iphonesimulator")


def run(*args, cwd=None):
    print("+", *args, flush=True)
    subprocess.run(args, cwd=cwd, check=True)


def prepare(work, cache):
    native_sources(cache / "ort.tar.gz", work / "onnxruntime")
    # Point FetchContent at verified inputs. Unselected dependencies cannot fetch online.
    cmake = work / "onnxruntime/cmake"
    deps = cmake / "deps.txt"
    lines = []
    table = {entry["cmake"]: (cache / name, entry["url"])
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
    run("unzip", "-q", cache / "downloads/protobuf.zip", "-d", work / "vendor")


def compile_target(src, build, target, jobs, *options):
    run("cmake", "-S", src, "-B", build, "-G", "Ninja",
        "-DCMAKE_MAKE_PROGRAM=" + shutil.which("ninja"),
        "-DCMAKE_BUILD_TYPE=Release", "-DCMAKE_OSX_ARCHITECTURES=arm64", *options)
    run("ninja", "-C", build, "-j", str(jobs), "--quiet", target)


def runtime(work, sdk, jobs):
    cmake = work / "onnxruntime/cmake"
    # Otter uses the CPU provider only; no model conversion, WebGPU or npm toolchain.
    options = []
    if sdk != "macosx":
        options = [
            "-DCMAKE_SYSTEM_NAME=iOS", f"-DPLATFORM_NAME={sdk}",
            f"-DCMAKE_TOOLCHAIN_FILE={cmake}/onnxruntime_ios.toolchain.cmake",
            "-Donnxruntime_BUILD_APPLE_FRAMEWORK=ON",
        ]
    compile_target(cmake, work / sdk, "onnxruntime", jobs, f"-DCMAKE_OSX_SYSROOT={sdk}",
                   "-DCMAKE_OSX_DEPLOYMENT_TARGET=26.0", "-DCMAKE_DISABLE_FIND_PACKAGE_Git=ON",
                   f"-DONNX_CUSTOM_PROTOC_EXECUTABLE={work}/compiler/protoc",
                   "-Donnxruntime_BUILD_UNIT_TESTS=OFF", "-Donnxruntime_BUILD_SHARED_LIB=ON",
                   "-Donnxruntime_DISABLE_RTTI=OFF", "-Donnxruntime_DISABLE_EXCEPTIONS=OFF",
                   "-DFETCHCONTENT_TRY_FIND_PACKAGE_MODE=NEVER",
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


def mac_framework(work, output):
    framework = output / "macos-arm64" / FRAMEWORK
    version = framework / "Versions/A"
    headers = version / "Headers"
    headers.mkdir(parents=True)
    resources = version / "Resources"
    resources.mkdir()
    (framework / "Versions/Current").symlink_to("A")
    for name in ("Headers", "Resources", "onnxruntime"):
        (framework / name).symlink_to("Versions/Current/" + name)
    includes = work / "onnxruntime/include/onnxruntime/core"
    for header in [*(includes / "session").glob("onnxruntime_*.h"),
                   includes / "providers/cpu/cpu_provider_factory.h",
                   includes / "framework/provider_options.h"]:
        shutil.copyfile(header, headers / header.name)
    binary = version / "onnxruntime"
    shutil.copy2(work / "macosx/libonnxruntime.dylib", binary)
    run("install_name_tool", "-id", f"@rpath/{FRAMEWORK}/Versions/A/onnxruntime", binary)
    (resources / "Info.plist").write_bytes(plistlib.dumps(dict(
        CFBundleDevelopmentRegion="en", CFBundleExecutable="onnxruntime",
        CFBundleIdentifier="ai.onnxruntime", CFBundleInfoDictionaryVersion="6.0",
        CFBundleName="onnxruntime", CFBundlePackageType="FMWK",
        CFBundleShortVersionString="1.24.2", CFBundleSupportedPlatforms=["MacOSX"],
        CFBundleVersion="1.24.2", LSMinimumSystemVersion="26.0")))
    install_privacy(framework, work / "macosx")
    run("codesign", "--force", "--sign", "-", "--timestamp=none", framework)
    run("codesign", "--verify", "--strict", framework)
    return dict(BinaryPath=f"{FRAMEWORK}/Versions/A/onnxruntime", LibraryIdentifier="macos-arm64",
                LibraryPath=FRAMEWORK, SupportedArchitectures=["arm64"], SupportedPlatform="macos")


def assemble_runtime(work):
    output = work / "onnxruntime.xcframework"
    output.mkdir()
    libraries = [mac_framework(work, output)]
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
        shutil.copyfile(work / "onnxruntime" / name, output / name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path, help="New, empty output location (must not exist)")
    parser.add_argument("--cache", type=Path, default=HERE.parents[1] / ".build/runtime-inputs")
    parser.add_argument("--fetch", action="store_true", help="Fetch only missing pinned inputs")
    parser.add_argument("-j", type=int, default=8)
    args = parser.parse_args()
    work, cache = args.work.resolve(), args.cache.resolve()
    require(args.j > 0 and not any(c in str(work) + str(cache) for c in " ;\n"),
            "Use a positive job count and paths without spaces or semicolons")
    require(not work.exists(), f"Use a new build directory: {work}")
    obtain(cache, args.fetch)
    work.mkdir(mode=0o700, parents=True, exist_ok=False)
    os.environ.update(GIT_ALLOW_PROTOCOL="file", GIT_NO_LAZY_FETCH="1", PYTHONDONTWRITEBYTECODE="1")
    os.environ["PATH"] = str(Path(sys.executable).parent) + os.pathsep + os.environ["PATH"]
    prepare(work, cache)
    compile_target(work / "vendor/protobuf-21.12", work / "compiler", "protoc", args.j,
                   "-Dprotobuf_BUILD_TESTS=OFF", "-Dprotobuf_BUILD_EXAMPLES=OFF",
                   "-Dprotobuf_WITH_ZLIB=OFF", "-Dprotobuf_INSTALL=OFF")
    for sdk in TARGETS:
        runtime(work, sdk, args.j)
    assemble_runtime(work)
    output = work / "onnxruntime.xcframework"
    hashes = {str(path.relative_to(output)): sha(path)
              for path in sorted(output.glob("*/onnxruntime.framework/onnxruntime"))}
    receipt = dict(inputs=sha(HERE / "inputs.json"), slices=hashes,
                   xcode=subprocess.check_output(["xcodebuild", "-version"], text=True).splitlines())
    (work / "runtime.json").write_text(json.dumps(receipt, indent=2) + "\n")
    print("Built", work / "onnxruntime.xcframework", flush=True)


if __name__ == "__main__":
    main()
