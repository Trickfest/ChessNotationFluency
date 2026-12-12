# Staging source inputs locally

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
