# Build and verify the Apple runtime

Use the [ordinary workspace](../README.md#quick-start) for development. For
a distribution candidate use this separate workspace. Both use ONNX Runtime
1.24.2 and the same Otter model, vocabulary and CPU execution path. The regular
SwiftPM binary does **not** include this build’s SDK privacy resources.
Do not submit the quick-start product.

## Build locally

From a fresh checkout with sibling SwiftChessTools v1.5.0, use Xcode 27.2
on Apple silicon, Python 3.13 and the command-line tools. Use paths without
spaces or semicolons. Build and staging directories below must be new.
Keep generated files out of Git. Downloading the pinned dependencies and
endgames requires network access; playing does not.

```sh
bash Scripts/prepare-syzygy.sh
xcodebuild -resolvePackageDependencies -workspace ChessNotationFluency.xcworkspace \
  -scheme ChessNotationFluency -onlyUsePackageVersionsFromResolvedFile \
  -clonedSourcePackagesDirPath .build/engine-pins
python3.13 -m venv .build/runtime-tools
.build/runtime-tools/bin/python -m pip install -r Scripts/AppleRuntime/tools.txt
.build/runtime-tools/bin/python -B Scripts/AppleRuntime/build.py .build/runtime --fetch -j 8
.build/runtime-tools/bin/python -B Scripts/AppleRuntime/workspace.py \
  .build/runtime/onnxruntime.xcframework .build/candidate --checkouts .build/engine-pins/checkouts
```

- The [input list](../Scripts/AppleRuntime/inputs.json) pins Microsoft’s source
  and the dependencies used by the CPU-only configuration. `--fetch` downloads
  missing files only. Omit it to require a complete SHA-256-verified cache
  (`.build/runtime-inputs`, or `--cache DIRECTORY`). Do not substitute a vendor
  binary or remove a failing digest. Review updated inputs and terms first.
- Build a host protobuf compiler, then a versioned macOS framework and
  static iOS device/simulator frameworks, all arm64, deployment target 26.
  On iOS the build reconciles archive members before prelinking so identically
  named object files from different directories are preserved. No change to
  the user's Xcode installation, app sources or Swift package checkouts.
- Keep `runtime.json` with build evidence. It records the toolchain, input list
  hash and slice hashes for this build, not a guarantee of bit-identical
  results across machines. To supply Eigen sources, retain the verified
  `downloads/eigen-alt.zip`, Microsoft’s `cmake/patches/eigen` and resulting
  `macosx/_deps/eigen3-src` with the exact runtime version. The [app notice](../ChessNotationFluencyApp/Notices/CNF-Eigen-SOURCE.txt)
  points to the source and patch files; recheck them before release.
- Staging checks the workspace and project pins, the sibling’s build inputs
  and the runtime receipt. It extracts only the two pinned engine revisions,
  switches the **staged** Otter manifest to the local XCFramework, then creates
  a separate workspace referencing the real projects. Do not edit or move the
  temporary package copies. Regenerate after a pin or path change.

## Verify a candidate

```sh
export CNF_NATIVE_WORKSPACE="$PWD/.build/candidate/Native.xcworkspace"
export CNF_VALIDATION_ROOT="$PWD/.build/native-validation"
```

Use that workspace for Xcode and the [validation gate](Validation.md#required-local-gate).
The [exhaustive audit](Validation.md) runs once per candidate. Keep those two
variables set across any checkpoint resume. The product checks verify that
Xcode chose the local runtime, compare the selected binary with the staged
one before app signing, and verify the app and SDK privacy declarations.
Use `bash Scripts/verify-products.sh` to repeat just the product checks.

For local Release archive inspection, select the **ChessNotationFluency**
scheme in the staged workspace. For each archive or exported app set
`cnf_app` to the actual `.app` path and run:

```sh
CNF_NATIVE_RUNTIME=1 bash Scripts/verify-play-bundle.sh "$cnf_app"
```

To confirm the local artifact before signing, point the verifier at the
DerivedData source-package directory and the build directory containing the
selected framework (not the framework **inside** the app). Use `iphoneos`,
`iphonesimulator` or `macosx` as appropriate:

```sh
python3 -B Scripts/AppleRuntime/verify_selection.py "$CNF_NATIVE_WORKSPACE" \
  "$cnf_packages" "$cnf_products" iphoneos
```

The Mac framework is signed ad hoc for local use. iOS statically links
the library and Xcode embeds the SDK resources; the in-app executable
need not match the static archive. Check [privacy use](Privacy.md#required-reason-api-review)
and [distribution gates](EngineLicensing.md#before-distributing-an-engine-linked-build)
including signed entitlements separately. Local checks neither authorize nor
perform a distribution export, upload or public release.
