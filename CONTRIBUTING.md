# Contributing

For the engine replacement, start from `branch/otter-arasan` and follow the [simulator quick start](README.md#quick-start).
Use the workspace, not an individual project. The unsigned simulator build
does not need the maintainer's signing team or iCloud account. Use synthetic
PGNs and temporary profiles in tests. Prepare [Syzygy resources](BundledContent/README.md) before the first
build. Never commit downloaded tablebases, models, signing
material, local Xcode state or test profiles.

| If you change… | Where to verify it |
| --- | --- |
| Training, grading or the catalog | `ChessNotationFluencyTests` and the live practice flow. Keep training engine-free. |
| Scoresheet rules, saving or engine adapters | [PlayAndRecordTests](Docs/PlayAndRecord.md#local-validation), run serially in the isolated host. |
| Play & Record UI or Library copying | [Product checks](Docs/Validation.md#play--record-product-review) in the **ChessNotationFluency** scheme. The host cannot verify these. |
| Dependencies or model versions | Check Otter and Arasan pins in all three lockfiles, sibling SwiftChessTools, opening data, tablebases, model digests, notices and [built products](Docs/Validation.md#required-local-gate). |

## Before proposing changes

- Contributions to the 2.0 app must be compatible with AGPL-3.0-only.
  Preserve upstream attribution and review [the licensing checklist](Docs/EngineLicensing.md)
  before changing dependencies or model files. Never commit model weights.
- Keep changes focused. App navigation, practice, and storage belong here;
  reusable chess rules and board controls belong in
  [SwiftChessTools](https://github.com/Trickfest/SwiftChessTools).
- Run the smallest relevant local tests and describe what you checked. Use the
  [validation guide](Docs/Validation.md) for broader changes. Add a regression
  test when practical and an `Unreleased` changelog entry for user-facing changes.
- Avoid committing build products, signing material, workstation settings, and
  real profile or import data. In code, comment decisions and constraints that
  aren't evident from the implementation.

For a bug report, include the platform, OS and app versions or commit, and
short reproduction steps. Replace personal PGNs with a synthetic example and
redact screenshots and logs. Use the [support site](https://www.marktharris.com/apps/chess-notation-fluency/support/)
for App Store support and [private reporting](SECURITY.md) for security or
privacy issues.
