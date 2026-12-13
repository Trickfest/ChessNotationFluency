# Preparing a versioned source kit

There are three distinct checks: the local inventory, a quick rehearsal
with the existing prebuilt runtime, and the [native source rebuild](#native-source-rebuild).
The last check is the one to run for an actual source package. None
authorizes publication, signing for distribution or App Store upload.

## Stage the inventory

This is a **private inventory**, not a complete source kit or a distribution
check. Run it on macOS from the CNF checkout after the [developer setup](../README.md#quick-start):

```sh
bash Scripts/stage-source-inputs.sh
```

The script creates a fresh ignored directory under `.build` and prints its
path. It uses no network, signing credentials or Xcode build. It exports
**committed CNF HEAD only**, even if Xcode temporarily removes a lockfile.
A dirty CNF tree produces a warning. Uncommitted work will not be present.
After committing new changes, rerun the script and use the new output.
Resolve all warnings before comparing a candidate with a built app.

- The three sibling checkouts must be clean at the specified revisions.
  The workspace and both standalone projects must pin the same Maia revision.
  The staged ONNX and NNUE files are checked by SHA-256; their containing
  directories mirror the sibling layout expected by Xcode.
- If already available in `../MaiaEmbedded/.build`, the script also
  stages the pinned CSSLab sources, selected Mobile Maia conversion files
  and verified editable checkpoint. It compares notices against the local
  inputs, including Microsoft’s NuGet package when available. It does not
  copy the prebuilt runtime or entire caches. Inventory entries identify
  missing inputs. A mismatch or script failure leaves a partial directory;
  do not use it.
- From inside the printed directory, inspect `INVENTORY.txt`, then run
  `shasum -a 256 --quiet -c SHA256SUMS`. The manifest covers staged regular
  files except itself. It is not a signature or a check for extra files.

## Rehearse an unsigned application build

Use a trusted, freshly staged input directory and the **exact** Apple runtime
ZIP identified in [EngineLicensing.md](EngineLicensing.md#exact-inputs-for-the-local-20-build).
With Xcode and the SDKs already installed, substitute the printed path:

```sh
bash Scripts/rehearse-local-build.sh .build/cnf-source-inputs.XXXXXX /path/to/onnxruntime-1.24.2-nuget-apple.zip
```

Omit the ZIP argument to try the SwiftPM cache for that artifact. There is no
download fallback. A different ZIP, even with the same filename, must fail
the SHA-256 check. This is the Apple release artifact, **not** the NuGet file.

The helper verifies a fresh copy of the inventory, applies the [local path
overrides](../Scripts/local-build.patch) to that copy only, and extracts
the verified runtime there. Both projects in the workspace use the copied
MaiaEmbedded package, which uses the same copied SwiftChessTools as CNF
and the extracted XCFramework. The original staging directory and working projects remain
unchanged. It builds the production app twice with fresh DerivedData (arm64
Mac and generic iOS device, Release without signing), then runs the
[bundle checks](../Scripts/verify-play-bundle.sh) against each product.
Use matching scripts and notice files from the same source revision.
The result directory under `.build` contains binaries; **do not publish it**.

This exercises application compilation with local inputs, not a build of the
native runtime from source, a regeneration of model weights, a signed install
or a network isolation test. Before any binary distribution, complete the
[source and channel checks](EngineLicensing.md#before-distributing-an-engine-linked-build),
including the runtime source and offline build dependencies, checkpoint
grants and clean rebuild. Recheck the exact contents and regenerate checksums
for that separate kit. Do not publish this rehearsal directory.

## Native source rebuild

Use the [packaging tools](../Scripts/SourceKit/) separately from the
app commit. The [lock](../Scripts/SourceKit/inputs.json) is deliberately
candidate-specific. It identifies the app, four upstream projects and
the converter, the exact initial inventory and the Apple-platform runtime
receipt, and all additional public inputs. The kit includes original
license documents, native sources, local archives, the model files and
the [rebuild guide](../Scripts/SourceKit/README.md). It does not embed
the prebuilt Apple runtime.

The lock beside the assembler is updated **after** freezing the app revision.
The copy under the app's own `Scripts/` at that earlier revision necessarily
describes a prior snapshot. The top-level `SourceKit/inputs.json` inside the
kit, not the older copy inside the exported app tree, identifies the build.

1. Use a clean checkout of the specified app revision with the three
   specified siblings. Provision both models, the upstream sources, the
   editable checkpoint and the reference NuGet package before staging.
   Verify every line of the inventory. Its generic closing warning is a
   reminder of work the assembler does, not an archive to be published.
2. Verify the reference Apple ZIP digest in [EngineLicensing.md](EngineLicensing.md#exact-inputs-for-the-local-20-build)
   before extracting it. Pass the extracted `onnxruntime.xcframework`
   directory, not a compiled replacement, to the assembler. It takes
   only the receipt, license and notices from this directory.
3. For a different snapshot, review and update the version, build,
   revisions and digests in the separate packaging lock. Hash the staged
   `SHA256SUMS` and reference `maia-runtime-receipt.json` with SHA-256.
   Verify provenance **before** changing any pin. Keep the packaging
   revision separate so the app commit does not have to contain its own
   hash. Update and test the local-path patch and guide if necessary.
4. From the directory with the packaging scripts, supply absolute paths
   for the verified inventory, input cache, extracted reference and a
   **new** output directory, all outside tracked files. For example:

   ```sh
   python3.13 -B Scripts/SourceKit/assemble.py /path/to/inventory /path/to/cache \
     /path/to/onnxruntime.xcframework /path/to/new-output --fetch
   ```

   Omit `--fetch` to require an already populated cache. Fetching is
   opt-in and only for missing, pinned public files. Do not repurpose a
   partially written output. Keep the archive and independent checksum
   together. Compare a second assembly on the same toolchain.
5. In the output directory run `shasum -a 256 -c *.tar.gz.sha256`, then
   extract the verified archive to an empty directory outside any repo.
   Follow its top-level README from that directory. Do not run a build
   directly against the checkout used for staging. Verify the model
   re-export, all three framework slices, the release app builds,
   bundle contents and the real engine test host. Record evidence outside
   Git. Rebuild and test again if any inputs change.

This recipe builds arm64 slices locally using Microsoft's pinned CMake
dependencies. Microsoft's Mac packaging instead uses vcpkg; in particular
its Dawn overlay specifies `4cb1f9be`, while the CMake route uses
`13c1635a`. Do not present the latter as an exact source match for a
binary made by the former. Build the release from the reviewed kit's working copy using the local
runtime, not from a fresh checkout with the vendor binary. Preserve the
working copy and prove that the signed archive used the same inputs. Do
not change the release runtime without rebuilding and retesting the kit.

Use the [outer kit's privacy verifier](../Scripts/SourceKit/README.md#runtime-privacy-resources)
on the actual archived apps and again after extracting each local export.
Pass the `.app` path, not the enclosing `.xcarchive`, IPA or installer. Also
run `Scripts/verify-play-bundle.sh` from the matching app checkout for the
app's own declarations, notices and model hashes. A successful check of a
development build against a prebuilt runtime is not evidence of the native
framework's privacy resources.

## Source-access copy

For a separately approved binary, set the planned release tag before
freezing and packaging that candidate. Replace each placeholder below
with the **verified** version-specific details. Put this beside the
matching binary; do not rely on a repository homepage or GitHub's
automatic source ZIP. After authorized source publication, test access
signed out, including the Settings link, before distributing any binary.

> Source for Chess Notation Fluency [version] (build [number]) is available
> free at [permanent release URL]. Download [source archive filename] and
> [checksum filename]. Read the top-level README for build and installation
> instructions, the bundled models, and the location of the engine and
> library sources, including Eigen and its MPL 2.0 notices.
