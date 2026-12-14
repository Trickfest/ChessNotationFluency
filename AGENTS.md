# Chess Notation Fluency Guidance

This file applies to the Chess Notation Fluency repository. Read `README.md`,
`CONTRIBUTING.md`, and the relevant sections of `Docs/InformationArchitecture.md`,
`Docs/DesignSystem.md`, and `Docs/Validation.md`. In a multi-repo workspace,
also follow any applicable parent guidance; this file is more specific.

## Repository Status And Visibility

Do not change repository visibility without explicit owner authorization. Do
not put personal profiles, user imports, signing material, or private release
records in Git. Sample data for tests, issues, or documentation should be synthetic.

The local source version is not evidence of App Store availability. Check live
App Store Connect state before claiming submission, review, or release status.
Do not upload, submit, tag, release, or change account settings without explicit
authorization.

## Approved Design Contract

Preserve the information architecture, board-first fixed training stage, native
platform adaptation, and visual language described in the owning design docs.
Ordinary launches use real catalog-backed practice; design fixtures are Debug
review tools, not functional or persistence evidence.

The full 5,000-game offline catalog and personal PGN import are included by
default on iPhone, iPad, and Mac. Do not reintroduce payment, restore, or
transaction checks. Imported games remain separate from practice statistics.
The app uses private iCloud storage when available and a private local
fallback; do not add accounts or a public backend.

The legacy non-consumable App Store product is a separate distribution concern.
Follow the rollout gates in `Docs/Validation.md` before retiring it; local
removal of the purchase flow does not remove the product from sale.

Material changes to approved layout or interaction require renewed user review.
The physical-iPad Full Keyboard Access Tab-order limitation is accepted; retain
normal hardware-keyboard SAN entry and native Mac keyboard navigation.

## Architecture Boundary

- Use native Swift and SwiftUI for the product experience.
- Consume `ChessCore`, `ChessUI` and `ChessUCI` from sibling `../SwiftChessTools`.
- Keep app-specific presentation, session, grading, catalog, storage, and
  product behavior here.
- Move code into `SwiftChessTools` only when it is genuinely reusable across
  chess applications. Follow that repo's `AGENTS.md` and documentation/testing
  requirements when doing so.
- Keep 1.x, normal practice and the training framework engine-free. In 2.0,
  only Play & Record owns the local Otter opponent and optional Arasan
  score. Use both packages’ bundled weights. Prepare the tablebases with
  `bash Scripts/prepare-syzygy.sh` before building, and keep the generated
  opening index in Git. Never add model weights here or runtime downloads.
  Game saves stay outside profiles and iCloud. Only an explicit Library copy
  may sync. Follow `Docs/AppleRuntime.md` and `Docs/EngineLicensing.md` for
  distribution candidates.
- Preserve compatibility with released private-data formats. Do not reset user
  data or add migrations without a reviewed need and focused coverage.
- Preserve the sibling dependency during local development unless the user
  explicitly requests a remote package dependency.

## Validation

Use `ChessNotationFluency.xcworkspace` for both the `ChessNotationFluency`
and `PlayAndRecord` schemes. Opening a standalone project bypasses the
workspace's local SwiftChessTools override for OtterEmbedded.

Start with the [simulator quick start](README.md#quick-start) and use focused
checks for isolated changes. Normally run `Scripts/validate.sh` after UI, test,
or project-configuration changes. It
executes the full iPhone unit/UI suite, compact-iPhone and representative iPad
UI/layout checks, Mac unit tests/build, and runtime framework-layout checks.
Follow `Docs/Validation.md` for direct-launch review commands. Local validation
is required; GitHub-hosted workflows are optional diagnostics and must not
become a release gate.

The all-5,000-game distractor audit is deliberately exhaustive, expensive, and
platform independent. Run it exactly once in the macOS unit stage of the full
gate; its iOS invocation is an intentional skip. Keep the focused SAN edge-case
and representative catalog checks on every platform. Do not duplicate the
exhaustive audit across Apple destinations. It remains required after shipping-
catalog, canonical-SAN, or distractor-generator changes and before release.
For future gates, ask the user to run this one audit in iTerm, inspect its
`.xcresult`, and only after confirming a same-revision pass resume the remaining
gate with `SKIP_EXHAUSTIVE_MAC_AUDIT=1`. Do not start the expensive audit through
the assistant unless the user requests a different workflow.

Keep generated products, DerivedData, SwiftPM caches, signing material, and
Xcode user state untracked. Update product and validation documentation when
the project structure or required checks change.
