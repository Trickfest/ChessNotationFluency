# Licensing and distribution for CNF 2.2

CNF’s own code, documentation and icon use the [MIT License](../LICENSE).
This does not change previous grants or any vendor’s terms. See the
[content and software notices](../THIRD_PARTY.md), including the distinction
between distributing the icon and implying endorsement. The owner confirms
authorship of the icon. Repository authorship and comparison of the engine
adapters with the previously linked packages did not identify another
licensor for CNF-owned work. Preserve the license files in historical revisions.
Do not reintroduce the old engines, weights or bindings into distribution builds.

## Exact inputs for the local 2.2 build

- [Workspace pins](../ChessNotationFluency.xcworkspace/xcshareddata/swiftpm/Package.resolved):
  OtterEmbedded 1.0.0 and ArasanEmbedded 1.8.1. Use the same revisions in
  both project locks. The local SwiftChessTools override is **v1.8.0**,
  commit `c5c6e40c4926635ca41897a0e373485dda4bd0bc`. All three wrappers
  or libraries share the app's MIT notice; their assets and upstream software
  do not. Compare the [package inventory](PlayAndRecordArchitecture.md#build-and-platform-boundaries)
  and the actual checkout, not just the tag names.
- Otter includes [Peargent Labs’ model](https://huggingface.co/peargentlabs/otter-chess),
  policy vocabulary and MIT notice. Arasan includes the native engine,
  its network and Fathom. Preserve both Jon Dart's engine and network terms
  and the separate Fathom notice. No in-app asset download or user model setup.
- ONNX Runtime 1.24.2 uses the C API. The default Otter development artifact
  is pinned by SHA-256 in its [manifest](https://github.com/Trickfest/OtterEmbedded/blob/fe922c6404aff1ee8f505866527f2899e0273e56/Package.swift).
  Microsoft’s MIT notice alone is not the complete inventory. Include
  [its notices](../ChessNotationFluencyApp/Notices/CNF-ONNXRuntime-Notices.txt)
  and [Eigen source locations, patches and MPL 2.0 terms](../ChessNotationFluencyApp/Notices/CNF-Eigen-SOURCE.txt).
  Verify the exact source remains available, including any changes to covered
  files; retain a copy for continued access. See [Mozilla's distribution FAQ](https://www.mozilla.org/en-US/MPL/2.0/FAQ/).
- For [openings and endgames](../BundledContent/README.md), retain CC0
  attribution, the table selection and checksums. These are data, not
  a linked table generator. The training catalog remains separate.

## Before distributing an engine-linked build

1. Use the [source-built runtime workspace](AppleRuntime.md). Verify a fresh checkout, exact source and asset pins, toolchain, required
   privacy declarations and the resolved package graph. Record the app revision
   and selected versions with the private build evidence, not in app data.
2. Check [SDK packaging requirements](https://developer.apple.com/support/third-party-SDK-requirements/),
   including repackaged Abseil and Protobuf, runtime privacy manifests and
   signatures where applicable. Review the [actual API uses](Privacy.md#required-reason-api-review).
   A working debug build or app-level manifest alone is not distribution evidence.
3. Check the archived iOS and Mac products and exported apps, not just the
   source tree. Verify architecture, runtime libraries, models, notices,
   privacy resources, signing, entitlements, sandbox, iCloud configuration
   and version. Repeat after dependency, packaging or signing changes.
4. Check **Settings → Acknowledgements → Licenses & Source** offline. The app
   must not point at an unrelated or private source revision. Only enable
   the optional tagged source link for a release whose exact tag will be public.
   The vendor source links are independent of CNF visibility.
5. Keep publication, signing for distribution, uploads and submission separate
   from local verification. Review channel terms and updated vendor licenses
   before distribution. The license on CNF itself is not approval of a binary
   from Apple or any third party.
