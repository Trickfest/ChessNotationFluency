# CNF 2.0: licensing and distribution

## Replacement direction

The [development workspace](PlayAndRecordArchitecture.md#build-and-platform-boundaries)
now uses Otter and Arasan. The build 9 decision and source-kit instructions
below concern the previous Maia and Stockfish combination, not this branch.
Changing the app's own code to MIT is a separate, pending step. Do not
relabel old commits, third-party assets or dependencies as MIT.
Before switching, audit the resolved packages, linked products, sources,
models, runtime notices, tablebases, opening data and final bundles.
Update the license, credits, in-app notices and distribution checks together.
Keep CNF private until publication is separately approved.

## Build 9 decision

**Use AGPL-3.0-only for the engine-enabled app. Keep 1.x under MIT.**
[LICENSE](../LICENSE) and [the grants and credits](../THIRD_PARTY.md)
apply to the 2.0 tree. The [1.x MIT notice](../ChessNotationFluencyApp/Notices/CNF-MIT.txt)
still applies to 1.x material. Neither license change nor attribution
relicenses upstream work. All play is local. Maia-3 picks the opponent's
moves; Stockfish only evaluates. Turning a feature off does not unlink it.

**Distribution decision (December 12, 2026): source first, then a
separately reviewed Apple build.** Prepare a public repository and a free,
versioned source kit for each engine-enabled release. Verify the kit without
a developer account before distributing the corresponding binary. Use the
kit's native runtime recipe for the release, not the convenience binary
from the development checkout. Give recipients clear source directions on
the product page and in the app. Identify each component and its terms in
review notes. Keep older kits available.

The App Store is the intended binary channel, not a finding of compatibility.
The outstanding question is the restrictions on a recipient's copy, not
the price. Source publication, similar apps on the store and Apple's review
do not resolve it. This is an engineering review, not legal clearance. No
exception or private permission is assumed. If obligations cannot be met
together, do not distribute that binary. Source-only distribution and the
engine-free 1.x line remain alternatives.

## Exact inputs for the local 2.0 build

Use [project setup](../README.md#quick-start) and check each dependency
again for a candidate. A SwiftPM pin **does not** pin a local sibling.
The [app notices](../THIRD_PARTY.md) identify the licenses for each part.

| Input | Source revision and role |
| --- | --- |
| [SwiftChessTools 1.5.0](https://github.com/Trickfest/SwiftChessTools/tree/782a52d28e833cfb3471352cafc5c9d3841fd6ec) | `782a52d28e833cfb3471352cafc5c9d3841fd6ec` · local ChessCore, ChessUI, ChessUCI, including the [upstream MIT credits and art](../ChessNotationFluencyApp/Notices/CNF-SwiftChessTools.txt). |
| [MaiaEmbedded 2.2.0](https://github.com/Trickfest/MaiaEmbedded/tree/631b167d5a2d18922346ca2b468ed6f3b41b62a4) | `631b167d5a2d18922346ca2b468ed6f3b41b62a4` · direct SwiftPM product. Keep its [notices](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/THIRD_PARTY_NOTICES.md), [model manifest](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Resources/Models/maia3-79m.json) and build scripts. |
| [CSSLab Maia-3](https://github.com/CSSLab/maia3/tree/1e13597c42d4858b7cfd7cfdae01e297263364b2) | `1e13597c42d4858b7cfd7cfdae01e297263364b2` · [AGPL](https://github.com/CSSLab/maia3/blob/1e13597c42d4858b7cfd7cfdae01e297263364b2/LICENSE), encoding and model sources. |
| [79M checkpoint](https://huggingface.co/UofTCSSLab/Maia3-79M/blob/a107d6ceb7b298cb04ae1da4edffe2939858b894/README.md) | `a107d6ceb7b298cb04ae1da4edffe2939858b894` · upstream model card, original PyTorch checkpoint and AGPL grant. |
| [Mobile Maia](https://github.com/Dash1971/maia-chess-android/tree/5f6743eed5491d2e8413fe0dfd1f8ef612d0aa84) | `5f6743eed5491d2e8413fe0dfd1f8ef612d0aa84` · keep `LICENSE`, attribution, `MODEL_PROVENANCE.md`, `tool/export_maia3_onnx.py`, `tool/requirements-maia3-onnx.txt` and the exact converted model. PyTorch 2.2.2, opset 17, IR 8. The [conversion](https://github.com/Dash1971/maia-chess-android/blob/main/MODEL_PROVENANCE.md) retains the model's terms. |
| [Microsoft ONNX Runtime](https://github.com/microsoft/onnxruntime/tree/058787ceead760166e3c50a0a4cba8a833a6f53f) | `058787ceead760166e3c50a0a4cba8a833a6f53f` · [NuGet 1.24.2](https://www.nuget.org/packages/Microsoft.ML.OnnxRuntime/1.24.2) native runtime. Preserve the source, [Apple repackaging script](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Scripts/provision-onnx-runtime.py), build dependencies and package receipt. |
| [ONNX Objective-C bindings](https://github.com/microsoft/onnxruntime-swift-package-manager/tree/b7fb7f7dea8a2469e6335d95a61b8f36d0dc83b2) | `b7fb7f7dea8a2469e6335d95a61b8f36d0dc83b2` · sources already in MaiaEmbedded. See [runtime provenance](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Docs/Provenance.md). |
| [StockfishEmbedded 1.17.1](https://github.com/Trickfest/StockfishEmbedded/tree/9c4d12b225f3f9e0a96ad873841bb195d08ec83e) | `9c4d12b225f3f9e0a96ad873841bb195d08ec83e` · local SFEngine, including unmodified [Stockfish](https://github.com/official-stockfish/Stockfish/tree/feb944e2d7a5549e46a7fa741422e2729b4be706) at `feb944e2d7a5549e46a7fa741422e2729b4be706`; retain AUTHORS and Copying.txt. |
| [NNUE weights](https://github.com/official-stockfish/networks/blob/master/nn-6abd563d6cfa.nnue) | Official [CC0 network collection](https://github.com/official-stockfish/networks/blob/master/README.md). Retain the [upstream acknowledgements](https://github.com/official-stockfish/Stockfish#acknowledgements) and verify [network provenance](https://github.com/Trickfest/StockfishEmbedded/blob/v1.17.1/Docs/Provenance.md). |

The ONNX and NNUE are app resources. The checkpoint and runtime archives
are build/source inputs, **not** additional downloads for players.
SHA-256 digests for the candidate inventory:

```text
3fc6181d5db789b45a15305732148757ae74efa3e0028e81ba335b462dac45c2  maia3-79m.pt
3454b03ae78baa64a87b345fdb1a457265d912caec531039b074f07eda0d8010  maia3-79m.onnx
6abd563d6cfaffd0d648c21bfd0417a90984907ea824c45cf21da6d211a708df  nn-6abd563d6cfa.nnue
782564d3d68e87269ea1812cc94710ad06fe014faf093f01a6f89d0bd58719d3  microsoft.ml.onnxruntime.1.24.2.nupkg
99d4d32b79e4c951a45e322e3c4c5eb08171d9b0199b68dd5c0d4c11a9e32c1d  onnxruntime-1.24.2-nuget-apple.zip
```

## What open sourcing accomplishes

Read [AGPLv3](https://opensource.org/license/agpl-3.0) and
[GPLv3](https://opensource.org/license/gpl-3.0) together:

- **Sections 1, 4–6 and 13.** Treat these linked Swift/C++ libraries as part
  of one combined program, not independent files on a disk. In-process UCI
  messages do not change that assumption. Section 13 of each license permits
  the combination: GPLv3 still governs the GPL part and AGPLv3 the AGPL part.
  Under these grants, plan for AGPLv3 terms on the Maia-linked application
  with the GPLv3 portion identified separately, not an MIT-only binary.
  Original MIT files retain their grants and notices. Changing
  the repository's license alone neither relicenses upstream work nor
  resolves store restrictions.
- **Private use vs. distribution.** Section 2 distinguishes private use from
  giving others copies. Offline play does not itself create remote interaction
  with a modified program under AGPL section 13. It does not remove ordinary
  source obligations when distributing copies. A hosted engine would raise
  separate network-source and privacy questions and would miss the offline goal.
- **Sections 10 and 12.** Recipients must be able to exercise the licensed
  rights without additional restrictions. If both sets of duties cannot be
  met, the licenses do not authorize distribution on those terms. Providing
  another, unrestricted download does not automatically cure the store copy.

## Apple distribution questions

The [public Apple Developer Program License Agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/)
applies Schedule 1 to free apps. Check the [binding English agreement](https://developer.apple.com/support/terms/)
before distributing, including any changes and territory-specific terms.
The October 29, 2026 agreement was checked against the points below.
Keep account records and agreement copies out of the source package.

1. Section 3.3.4(A)(v) requires compliance with open-source licenses and
   protection of Apple's proprietary software. Section 5.1 requires the
   developer to warrant compatibility with signing and content protection.
   Schedule 1 sections 1.2 and 4.1 cover Apple's distribution role, security
   measures and the developer's rights assurances.
2. Apple's [standard EULA, paragraph a](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/)
   restricts redistribution. Its open-source exception for certain copying,
   modification and similar restrictions does not clearly override the
   separate redistribution prohibition. A [custom EULA](https://developer.apple.com/help/app-store-connect/manage-app-information/provide-a-custom-license-agreement/)
   still has to meet Schedule 1 section 3.2 and Exhibit B items 1–2:
   [minimum terms](https://www.apple.com/legal/internet-services/itunes/dev/minterms/)
   include nontransferable use on Apple products and the applicable
   [Usage Rules](https://www.apple.com/legal/internet-services/itunes/us/terms.html).
   This is the main tension with sections 10 and 12, even for a free app.
   Resolve whether those restrictions apply to redistribution of the
   covered program itself, not just to access to Apple's service.
3. Assess content protection separately under both licenses' section 3.
   Section 6 installation information depends on the transaction, including
   whether possession and use of a qualifying device are transferred.
   Do not assume an app download alone triggers it or that private signing
   keys should be published. Never include credentials in source archives.
4. [TestFlight's own terms](https://www.apple.com/legal/internet-services/itunes/testflight/)
   limit use to beta testing and restrict copying, modification and transfers.
   It is not a licensing workaround. App Review approval would not grant
   rights from upstream authors.

## Before distributing an engine-linked build

Treat this as a checklist, **not** an assertion that an archive or a
public URL exists. Repeat it for each release. Source publication, visibility,
upload and release all need separate owner approval.

1. **Prepare the candidate.** Choose a unique `v<version>-b<build>` source
   tag (for example, `v2.0.0-b9`). For a binary planned for publication, set
   `publishedSourceTag` in [LicenseNoticesView](../ChessNotationFluencyApp/LicenseNoticesView.swift)
   to that tag before freezing the source. A mismatched or unset tag shows
   the private-build message. Record CNF version, build number, commit,
   platform, Xcode/SDK versions and the inputs above. Preserve dated change,
   attribution and warranty notices. Update matching app labels and [offline
   texts](../ChessNotationFluencyApp/Notices/) from those revisions. For
   Microsoft, take both `LICENSE` and `ThirdPartyNotices.txt` from the resolved
   XCFramework root, not just the bindings. The checked-in copies normalize
   CRLF to LF; check other text verbatim. The CC0 text is the [standard
   dedication](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en)
   from Mobile Maia's `assets/openings/LICHESS_OPENINGS_CC0.txt`.
2. **Assemble a separate offline source kit.** Start with the
   [local inventory and native rebuild](SourceInputs.md); inspect the
   inventory and fill any gaps. The inventory alone is not a kit. Archive the application,
   Xcode workspace, projects and lockfiles, scripts, catalog, editable artwork
   and exact dependency source trees (including non-system runtime sources,
   interface files, submodules, generator and packaging inputs). Include
   the editable checkpoint, model source, converter and requirements, the
   actual ONNX and NNUE files, instructions to reproduce the export and
   check its output, licenses, checksum manifest and build/install instructions.
   Preserve original notices for every included file. For Eigen, include
   the editable headers, applicable patches and licenses, and tell
   recipients where to obtain the matching source under
   [MPL 2.0 §§3.1–3.2](https://www.mozilla.org/en-US/MPL/2.0/#distribution-of-executable-form).
   See the [kit index](../Scripts/SourceKit/README.md#source-and-notice-map).
   Include guidance for
   using local package sources and provisioning one's own identifiers and
   signing; do not include Apple SDKs, keys, profiles, accounts, personal
   data or build caches. Keep large inputs out of source control. A hash,
   moving branch, prebuilt runtime alone or download script is not the kit.
3. **Prove the kit works.** Use only its contents, documented system tools
   and the recipient's signing identity for a clean, offline rebuild. Verify
   any separate runtime rebuild and dependencies, both bundled model hashes,
   the visible license texts and offline play on all three platforms. If
   upstream materials cannot be reproduced or mirrored under their terms,
   identify the gap before distribution.
4. **Provide exact source with each binary.** For the section 6(d) network
   route, prepare an immutable GitHub release at the tag from step 1,
   including the kit and checksums. After authorized
   publication, check the source link anonymously from the actual build and
   provide equivalent free access with clear directions beside every binary
   download, not only inside Settings. Keep prior kits accessible as required.
5. **Decide the channel separately.** Check the actual agreements, usage
   rules, signing and any content protection against both licenses. If the
   conflict above remains, hold the affected binary channel. Do not rely on
   a custom EULA, other chess apps, App Review approval or the existence of
   a source archive as clearance. If authorized to publish source only, avoid
   including prebuilt runtime or app binaries by accident.

## Bundled model delivery

Bundle the 316,034,244-byte ONNX and 138,360,528-byte NNUE with the app,
about **454 MB uncompressed** before code and runtime. This decision covers
the 2.0 app and its isolated test host. There is no player
download or separate pack. Verify [hashes and offline first launch](PlayAndRecordArchitecture.md#model-delivery)
independently of the distribution rights review.

Ship executable code and runtime in the signed app. Confirm the exact model
format is eligible as data, particularly the ONNX computation graph; generic
asset support is not approval. Review agreement section 3.3.1(B) and
[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
2.5.2, 4.2.3(ii) and 5.2. Disclose the feature and bundled models in review
notes and revisit [privacy](Privacy.md). No downloaded plug-ins or custom
operators. Keep practice and recording independent of engine initialization.

## Maintaining 1.x

For an engine-free 1.x build, retain the applicable MIT and artwork notices,
including SwiftChessTools, ChessKit and ChessboardKit. Verify that readable
copies accompany the product; acknowledgement links alone are insufficient.
