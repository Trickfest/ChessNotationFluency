# App Store Media Workspace

Status: Established on September 19, 2026 for version `1.0 (2)`.

The original manifest and assets are historical. For the 1.3.0 free update,
use a separate ignored workspace for candidate captures and upload evidence.
Remove paid disclosures and old purchase controls from replacement assets;
preserve the original raw files and checksums.

This document defines the local production workspace for the screenshot and
App Preview package approved in `Docs/AppStoreVisualStoryboard.md`. It keeps
large generated media out of Git while preserving a reproducible inventory and
an immutable relationship between raw captures, working files, final exports,
and upload evidence.

## Local Root

The workspace is:

```text
.build/app-store-media-1.0-build2/
```

The repository already ignores `.build/`, so original recordings, editable
projects, exports, and App Store Connect evidence cannot enter source control
accidentally. The durable structure and operating rules remain tracked in this
document.

## Directory Contract

```text
app-store-media-1.0-build2/
├── README.md
├── manifests/
│   ├── asset-manifest.csv
│   ├── capture-environment.md
│   ├── preflight/
│   └── state-snapshots/{iphone,ipad,macos}/
├── raw/
│   ├── iphone/{screenshots,app-preview}/
│   ├── ipad/{screenshots,app-preview}/
│   └── mac/{screenshots,app-preview}/
├── working/
│   ├── iphone/{screenshots,app-preview}/
│   ├── ipad/{screenshots,app-preview}/
│   └── mac/{screenshots,app-preview}/
├── final/
│   ├── iphone/{screenshots,app-preview}/
│   ├── ipad/{screenshots,app-preview}/
│   └── mac/{screenshots,app-preview}/
└── upload-evidence/{iphone,ipad,mac}/
```

The manifest begins with all 18 screenshots and three App Previews in `planned`
state. It records the expected output dimensions, paid-feature disclosure,
source environment, raw checksum, and review state for every asset.

The reproducible disposable profile, Release artifacts, simulator identities,
Mac isolation boundary, and visual preflight are documented in
`Docs/AppStoreCaptureEnvironment.md`. The ignored `preflight/` images are
readiness evidence, not raw App Store assets.

## Stable Asset Names

Each platform uses the same screenshot order and slug:

1. `01-watch-and-write`
2. `02-read-and-play`
3. `03-configure-practice`
4. `04-progress`
5. `05-full-library`
6. `06-pgn-import`

The preview slug is `app-preview`. A suffix may describe a genuine additional
take, such as `-take02`; never overwrite an earlier raw take.

## Preservation Rules

1. Raw captures are append-only. Never edit, rename, recompress, or overwrite a
   raw file after its checksum is recorded.
2. Copy the selected raw take into `working/` before cropping, captioning,
   grading, retiming, or otherwise editing it.
3. Pixelmator Pro working documents and Final Cut Pro libraries belong under
   `working/`. They are production sources, not final uploads.
4. Place only validated, App Store-ready PNG and H.264 files under `final/`.
5. Store App Store Connect product-page previews and upload confirmations under
   `upload-evidence/` without mixing them with final upload files.
6. Record SHA-256 for every selected raw source and final export. Final files
   must remain traceable to a named raw source and working project.
7. Do not use the owner's normal profile, imported games, usernames, URLs,
   email addresses, notifications, or other private content.
8. Do not place signing assets, credentials, or App Store Connect contact data
   in the media workspace.
9. Do not delete rejected takes until the complete product page is uploaded,
   previewed on every platform, and owner-approved.

## Production Toolchain

Creator Studio editions installed on the capture Mac at workspace creation:

- Final Cut Pro Creator Studio `12.3 (450152)`
- Pixelmator Pro Creator Studio `4.3 (3.0.75)`
- Motion Creator Studio `6.3 (450156)`
- Compressor Creator Studio `5.3 (450131)`
- Logic Pro Creator Studio `12.3.1 (6682)`

Pixelmator Pro is the primary screenshot compositor. Final Cut Pro is the
primary App Preview editor. Compressor is available for an exact delivery
encode if Final Cut Pro's direct export does not satisfy a target. Motion and
Logic Pro are optional; the approved visual treatment is restrained and the
previews contain no audible narration, music, or effects. The final iPhone and
iPad previews have no audio stream. The final Mac preview includes an enabled
silent two-channel AAC track at 48 kHz because App Store Connect required an
enabled audio track for that delivery.

The Mac also provides `sips`, `qlmanage`, `mdls`, `screencapture`, Xcode's
`simctl`, `avconvert`, and `afinfo` for capture and independent output
inspection. FFmpeg is not required for the approved workflow.

## Completion Gate

Before moving beyond media-workspace preparation:

- the entire directory contract exists;
- the 21 planned assets appear once in the manifest;
- paid disclosures are required only for screenshots 5 and 6;
- the binary workspace is ignored by Git;
- the production apps and built-in inspection tools are available; and
- the repository contains only this durable documentation change.
