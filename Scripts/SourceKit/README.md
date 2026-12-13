# Chess Notation Fluency 2.0.0 (7) — private source rebuild

Use the adjacent SourceKit tools. No permission to publish or distribute binaries is implied.

**App revision:** `883e9331ba4969f917295657fa3f42fa3ceb38cb`. This is the
private, unsigned, Apple Silicon recipe for this source snapshot, not the
1.x app or a published release. `SourceKit/` and this guide are separate
packaging tools, not part of that application commit. The app's source link
is deliberately inactive. There is no warranty. Do not publish build outputs.

## Rebuild from the extracted folder

Verify the **outer** checksum against a trusted copy before extraction. Use a
new local directory without spaces or semicolons. Don't open the embedded
Xcode workspace until after the native step: the pristine app checkout
still references remote packages. Run commands from the top of the kit.
Keep all work/output folders **outside** this tree. Use a clean directory
for each new attempt. Allow about 25 GB of free space.

Prerequisites: Apple Silicon Mac, selected Xcode (tested with 27.2, 27B52,
macOS and iOS SDKs 27.2), standard command line tools, Node.js/npm (tested
26.15/11.21), Python 3.13 for the build and optionally Python 3.12 for
conversion. Use known-good tools; no Apple SDK, Xcode, interpreter, signing
identity or Python wheel is included. **Install the tools before going
offline** or supply your own wheel directory using `--no-index --find-links`.
The two Python environments are intentionally separate. The older Python
ONNX package is only an export checker, not the app's native runtime.

```sh
python3.13 -B SourceKit/build.py verify
python3.13 -m venv ../native-tools
../native-tools/bin/python -m pip install -r SourceKit/tools.txt
python3.12 -m venv ../export-tools
../export-tools/bin/python -m pip install -r SourceKit/converter.txt
```

With the tools ready, no network is needed. These commands can take several
minutes. Reduce `-j` on a smaller machine. The exporter uses the included
checkpoint and an isolated offline cache, runs the upstream comparison,
and fails if the output is not identical to the included ONNX. The export
step is independently repeatable and not required to compile the app.

```sh
../export-tools/bin/python -B SourceKit/export.py ../model-check
../native-tools/bin/python -B SourceKit/build.py native ../build -j 8
../native-tools/bin/python -B SourceKit/build.py apps ../build
```

The native step copies all editable inputs into `../build`, repoints Xcode
and SwiftPM **there only** using `ChessNotationFluency/Scripts/local-build.patch`,
and builds a host protoc and ONNX Runtime 1.24.2 from source. The app step
uses that XCFramework and fresh DerivedData to compile the production
workspace for arm64 macOS, iOS (iPhone and iPad) and iOS Simulator.
Check the reported paths under `../build/app-*/Build/Products`. Product
checks cover version/build, both model hashes, nine license/credit files,
the privacy manifest, runtime presence and shared ChessCore linkage.
The Mac framework receives a local ad hoc signature; no account is needed.
These app products are **not** signed for installation on physical devices.

For a local run, open **the copy** at
`../build/ChessNotationFluency/ChessNotationFluency.xcworkspace`, select
ChessNotationFluency and a recent arm64 simulator with no iCloud sign-in,
and Run. On your own hardware change the app and any companion test host's
team, signing and identifiers in the working copy. Replace the iCloud
container in both app entitlements and `FluencyProfileRuntime.swift` with
your own provisioned identifier, or remove iCloud capabilities and use the
local fallback. Retain the Mac app sandbox/file access. Use Xcode to pair
your own devices and install; do not use the author's team or storage.
No provisioned install is performed by the scripts.

For a repeatable Mac engine test (local ad hoc test host, temporary saves):

```sh
xcodebuild -workspace ../build/ChessNotationFluency/ChessNotationFluency.xcworkspace \
  -scheme PlayAndRecord -configuration Debug -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath ../build/check -skipPackageUpdates -disablePackageRepositoryCache \
  -parallel-testing-enabled NO -only-testing:PlayAndRecordTests \
  CODE_SIGN_IDENTITY=- test
```

For any actual candidate, also verify a cold offline launch, Maia reply,
Stockfish evaluation and readable Settings notices on Mac, iPhone and iPad.
A successful build is not that hands-on check.

## Source and notice map

- `SourceKit/inputs.json` records exact project revisions and upstream
  hashes. `SHA256SUMS` covers extracted files except itself. Keep the
  independent archive digest; these checks are not digital signatures.
- `ChessNotationFluency/LICENSE` (AGPL-3.0-only), `THIRD_PARTY.md` and
  `ChessNotationFluencyApp/Notices/` below the app project cover the
  combined app, 1.x MIT material, artwork, Lichess scores and credits.
  Keep each package's individual license, notices and source headers.
- `SwiftChessTools/`, `MaiaEmbedded/` (including Objective-C bindings)
  and `StockfishEmbedded/` are sibling sources. Stockfish is GPLv3:
  see `StockfishEmbedded/ThirdParty/Stockfish/{Copying.txt,AUTHORS}`.
  The exact NNUE under `StockfishEmbedded/Resources/NNUE/` goes with
  `networks.md` and `networks.LICENSE` (CC0).
- `model-card.md` records the upstream AGPLv3 grant at the pinned
  checkpoint revision. See `maia3/LICENSE`, `maia3-79m.pt`, the Maia
  model implementation in `maia3/`, the exporter, license and provenance
  in `mobile-maia/`, and `MaiaEmbedded/Resources/Models/` for the manifest
  and app ONNX file. Re-export is not retraining.
- `onnxruntime/` contains Microsoft's Apple-relevant native source,
  public interfaces, generators, patches and packaging recipes.
  `reference/` preserves original NuGet notices and the Apple package's
  inventory, **not** a receipt for the source rebuild. The reference package
  and other vendor libraries are not embedded as installable binaries.
  See also `MaiaEmbedded/Scripts/provision-onnx-runtime.py`.
- **Eigen (MPL 2.0):** editable source is in `downloads/eigen-alt.zip`,
  revision `1d8b82b0740839c0de7f1242a3585e3390ff5f33`. Its COPYING files
  are also under `reference/Eigen-*`. Microsoft's build sets
  `EIGEN_MPL2_ONLY` and applies both included `onnxruntime/cmake/patches/eigen/`
  patches. After building, inspect the resulting files at
  `../build/macosx/_deps/eigen3-src/` or the corresponding iOS directories.
  Keep the [MPL](https://www.mozilla.org/en-US/MPL/2.0/) source and notice
  accessible to recipients, including modifications to covered files.
- Other local archives in `downloads/` retain their license files. For
  Boost MP11 see `reference/Boost-LICENSE.txt` from Microsoft's notices;
  KleidiAI's notices are under `LICENSES/` in its source archive.
  Dawn uses Microsoft's five supplied patches and SPIR-V headers. The npm
  archives are pinned by the original shader lockfile and installed offline.

## Scope and differences

The recipe targets the app's minimum OS 26 on Apple Silicon, not every
platform Microsoft ships. On Mac it builds a dynamic library with Core ML,
KleidiAI and WebGPU; on iOS, static Core ML/XNNPACK slices. It uses the
pinned CMake inputs rather than replicating Microsoft's signing environment,
build farm, vcpkg configuration or Intel simulator builds. The result is a
**source-built substitute**, not a byte-identical rebuild of Microsoft’s
NuGet binaries. Retain the actual build recipe and matching inputs for any
future binary; recheck anything built via a different toolchain or dependency
path. Review source and distribution terms separately.

For the iOS slices, the assembler uses the original object paths rather
than the upstream flat extraction step, where duplicate basenames can
overwrite each other under Ninja. It checks every member against each
archive and runs the Apple prelink and static library steps. This change
is confined to the packaging recipe. The app checks verify Xcode’s selected
runtime hash for each destination, before any linker or embed processing.

The original archive URLs and hashes are in `SourceKit/inputs.json`. The
assembler keeps selected runtime directories; it omits unrelated platforms,
tests, example models and a Windows patch executable. It also omits unused
binary fixtures, archived examples and Gradle wrappers from selected ZIPs.
For these, use `SHA256SUMS` for the included extracts, not the download hashes.
`build.py` confines CMake's dependency paths to local files and adjusts
archive digests in the working copy, leaving source code and notices intact.
The original app and sibling revisions are never patched in the archive.

When distribution is separately approved, supply a durable, free, tested
link to this exact source and notices **next to each matching download** as
well as in the app. Ordinary repository ZIPs omit required material. Never
publish this private rehearsal, its work directories or account data as a
substitute for reviewing and freezing the actual release.
