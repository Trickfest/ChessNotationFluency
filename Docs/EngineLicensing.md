# CNF 2.0: engine licensing and Apple distribution

Decision recorded December 11, 2026 for [Play & Record](Post1EnhancementBacklog.md)
on iPhone, iPad and Mac. This is a development and distribution plan, not a
change to the current license or legal clearance to distribute a build.

## Decision

**Plan CNF 2.0 as a free, open-source AGPLv3 application.** Use the published
licenses as the starting point for local development. Do not wait for special
permission before prototyping. Use Maia-3 as the sole opponent and Stockfish
only for optional position evaluation. Both run on device. Practice and
human game recording must work without loading either engine.

- **1.x stays engine-free and [MIT licensed](../LICENSE).** The 2.0 decision
  does not withdraw existing MIT grants or relicense anyone else's work.
- **For 2.0**, apply AGPLv3 to CNF's own application code, retain Stockfish
  under GPLv3 and preserve all other applicable licenses and notices. Publish
  the complete source matching each distributed build and make license texts,
  credits and source links available in the app.
- **Before TestFlight or App Store distribution**, verify the terms for each
  channel, including whether a custom end-user license agreement (EULA) can
  preserve the rights granted by both licenses. If a conflict remains, hold
  distribution through that channel. A public repository or a custom EULA
  alone does not resolve it. Changing the license file, making the repository
  public and distributing builds are separate actions.

## What would ship

These inputs are used for the private prototype, not approved release pins.
Recheck the exact revisions, artifacts and notices before distribution.

| Component | Evidence and consequence |
| --- | --- |
| CNF and SwiftChessTools | CNF 2.0 targets AGPLv3. Retain MIT notices for reused 1.x code and SwiftChessTools, including [SwiftChessTools' upstream notices](https://github.com/Trickfest/SwiftChessTools/blob/main/NOTICE.md). Keep [catalog and branding terms](../THIRD_PARTY.md) distinct from code licensing. |
| Maia-3 opponent | [MaiaEmbedded](https://github.com/Trickfest/MaiaEmbedded#licensing) at `631b167` uses AGPL-3.0-only for its wrapper and adapts [CSSLab code](https://github.com/CSSLab/maia3/blob/1e13597c42d4858b7cfd7cfdae01e297263364b2/LICENSE). The [79M checkpoint](https://huggingface.co/UofTCSSLab/Maia3-79M/blob/a107d6ceb7b298cb04ae1da4edffe2939858b894/README.md) also says AGPLv3. The [Mobile Maia ONNX conversion](https://github.com/Dash1971/maia-chess-android/blob/main/MODEL_PROVENANCE.md) retains those terms. A Swift port or a format change does not supply new permission. |
| Microsoft runtime | [ONNX Runtime 1.24.2](https://github.com/microsoft/onnxruntime/blob/v1.24.2/LICENSE) and bindings are MIT. Preserve the actual framework's license, [third-party notices](https://github.com/microsoft/onnxruntime/blob/v1.24.2/ThirdPartyNotices.txt) and [artifact provenance](https://github.com/Trickfest/MaiaEmbedded/blob/main/Docs/Provenance.md). Its license does not cover the model. |
| Stockfish evaluator | [StockfishEmbedded](https://github.com/Trickfest/StockfishEmbedded#licensing) at `0b47e66e` is GPLv3. [Upstream](https://github.com/official-stockfish/Stockfish#terms-of-use) is vendored at `feb944e`; [engine headers](https://github.com/official-stockfish/Stockfish/blob/master/src/main.cpp) allow v3 or later. Use v3 for the analysis. The wrapper offers no alternate license. Disabling evaluation in Settings does not remove linked code. |
| Stockfish weights | The [specific NNUE file](https://github.com/official-stockfish/networks/blob/master/nn-6abd563d6cfa.nnue) belongs to the official [CC0 network collection](https://github.com/official-stockfish/networks/blob/master/README.md). Retain provenance and upstream credits. The network's terms do not replace the engine's GPL. |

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
accepted in the developer account and the intended territories before acting;
this review used public terms, not the account contract.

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
   rights from upstream authors. The [FSF's GNU Go case](https://www.fsf.org/news/2010-05-app-store-compliance)
   illustrates the risk, but concerned GPLv2 and older terms, not a ruling
   on this combination.

### Comparable apps

[ChessLab's App Store listing](https://apps.apple.com/us/app/chesslab-chess-trainer/id6793097336)
identifies both engines and points users to licenses and source in Settings.
[Chess Acuity's checklist](https://github.com/alexostar/chess-acuity-app/blob/main/docs/gpl-appstore-compliance.md)
proposes a custom EULA that gives the GPL priority in a conflict. These are
useful examples, not evidence of private permissions or proof that the same
approach satisfies Apple's terms for CNF.

## Before distributing an engine-linked build

1. **Identify the exact inputs.** Record dependency revisions, model and
   network hashes, conversion steps and license terms. Check the rights for
   Maia-3 code, checkpoint and ONNX conversion separately from Stockfish and
   its NNUE. Update [third-party notices](../THIRD_PARTY.md).
2. **Publish matching source.** Provide the exact Corresponding Source
   at no charge for each build, not just a moving branch. Include build and
   install scripts, dependency sources, required interfaces and non-system
   runtime sources. Preserve the preferred editable model form, export tools
   and hashes; verify model-specific obligations. A hash or download script
   alone is not the source. Provide clear access instructions alongside the
   binary and verify a clean rebuild from the published materials.
3. **Make the information easy to find.** In Settings, provide readable
   license texts, copyright and modification notices, dates, warranty
   disclaimers and a source link for the installed build. Check applicable
   interactive notices. Verify the notices offline on all three platforms.
4. **Review each channel separately before upload.** Compare Apple's actual
   agreements, usage rules and content protection with GPLv3 and AGPLv3.
   Evaluate a custom App Store EULA that preserves recipients' open-source
   rights while meeting Apple's minimum terms. Do not assume it changes
   TestFlight's terms. Document the basis for distribution or the unresolved
   conflict. Seek targeted legal advice or permission from the relevant
   rights holders if necessary. Do not silently change opponents, omit
   Stockfish or move play to a server to bypass a conflict.

## Bundled model delivery

Bundle the 316,034,244-byte ONNX and 138,360,528-byte NNUE with the app,
about **454 MB uncompressed** before code and runtime. This decision covers
both the private prototype and the intended 2.0 release. There is no player
download or separate pack. Verify [hashes and offline first launch](PlayAndRecordArchitecture.md#model-delivery)
independently of the distribution rights review.

Ship executable code and runtime in the signed app. Confirm the exact model
format is eligible as data, particularly the ONNX computation graph; generic
asset support is not approval. Review agreement section 3.3.1(B) and
[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
2.5.2, 4.2.3(ii) and 5.2. Disclose the feature and bundled models in review
notes and revisit [privacy](Privacy.md). No downloaded plug-ins or custom
operators. Keep practice and recording independent of engine initialization.

## Separate 1.x notice check

A filename and text search of the local 1.3.0 (6) iOS and Mac archives found
acknowledgement links but not full MIT notices. Before the next 1.x release,
verify inclusion of SwiftChessTools' license and its ChessKit and ChessboardKit
notices. Bundle readable copies if missing. This is independent of 2.0.
