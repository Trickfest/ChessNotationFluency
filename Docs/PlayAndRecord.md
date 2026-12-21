# Play & Record · isolated test host

**For product review, open [ChessNotationFluency.xcworkspace](../ChessNotationFluency.xcworkspace),
choose the ChessNotationFluency scheme, then Home → Play & Record.** See the
[product checklist](Validation.md#play--record-product-review) below the main
validation instructions. The rest of this guide is for the *separate*
PlayAndRecord test host. It shares CNF core source files, not CNF's app identity, iCloud
container, practice history, catalog or imported games. It has one local
game slot. Replacing or abandoning the game requires confirmation. A
finished game remains available until replaced. Share the verified PGN
as text before replacing it if you want to keep a copy.

## Run it

1. Open **[ChessNotationFluency.xcworkspace](../ChessNotationFluency.xcworkspace)** in Xcode.
   Select **PlayAndRecord**, then My Mac (Apple silicon), an iPhone or an
   iPad. The minimum OS is 26. Use the Debug configuration for the first
   run. Complete the developer setup below before building. A physical device
   needs development signing, Developer Mode and trust for the Mac.
   No App Store Connect action or iCloud setup is needed.
2. Press **⌘R**. Look for **Play & Record**, not the CNF practice Home.
   The first build may need internet for dependency resolution. The two
   models are **already part of the installed app**. Quit it, go offline,
   and launch it directly to check offline startup.

### Developer setup for a clean checkout

Before the first build, follow the same [quick start](../README.md#quick-start)
as the product app. Do not add weights, downloaded frameworks, build
products, device records, profiles or personal games to Git.

The shared workspace uses the local SwiftChessTools package, pinned
OtterEmbedded 1.0.0 (including ONNX Runtime 1.24.2) and ArasanEmbedded 1.8.1.
Each engine package includes its own network. Both schemes bundle the same
[tablebases and opening index](../BundledContent/README.md). Run
`bash Scripts/prepare-syzygy.sh` from CNF before the first build.
[Size and digest reference](PlayAndRecordArchitecture.md#model-delivery).

## Physical-device checklist

- **White:** start with Relaxed SAN and evaluation Off. Enter `e4`
  using the keypad or keyboard and submit. Play the reply on a real board.
  Is the large move easy to find? Try Repeat and enable speech from the
  sliders. Check VoiceOver separately. Only one voice should announce
  the reply. There is no speech recognition.
- **Verify:** tap Verify Position, compare the highlighted move and
  orientation, then return to live play. Tap an old move to review it;
  step back to your turn, choose Correct From Here, enter a legal
  replacement and confirm. Try Take Back. No stale score or old reply
  should appear. An invalid move should stay editable.
- **Black:** start a new game or rematch after saving anything you want.
  Otter opens. Change rating on your turn. Try On Demand → Evaluate,
  then Live, then Off. A positive number favors White, even as Black.
  Arasan never suggests a move. Try the flag menu to resign.
- **Recovery:** pause and resume. Switch apps and return. Force quit after
  a reply, launch again and resume. The saved reply must be identical;
  if a reply wasn't saved, only one is due. Rotate and resize when useful.
- **Record a Game:** enter `e4`, switch to Board and move the black
  pawn from e7 to e5. Check that B00 changes to C20. Try Undo, Redo and changing the continuation.
  No opponent, score or spoken move should appear. Try a result from
  the flag menu, inspect the PGN, then correct the result. For a quick
  forced ending use a fresh game: `f3 e5 g4 Qh4` in Relaxed; Strict
  requires `Qh4#`. The scoresheet must record the mate marker either way.

Use the production app to review the [recording editor](../README.md#editing-a-recording),
annotations, Copy PGN, native export and Save to Library. The isolated host
tests the underlying replay, save and PGN behavior. Its own controls do not
exercise the production editor, iCloud or Library paths.

## Measure on the phone

Start with the least powerful available phone, offline. Compare recording
alone, Otter with score Off, and Otter with Live scores. Start each comparison
in a fresh process so the peak is meaningful. Tap the gauge for the session's
first and warm reply times, score latency, save latency, current memory
footprint, peak resident memory and thermal state. The samples are held
in memory only. The reply timer measures inference including preparation,
not the subsequent save, speech or rendering.

For the extended hardware check, try 10 entry/exit cycles (Pause/Resume,
allowing a reply after each entry) and a 15-minute session per configuration.
Include several background/foreground transitions. Aim for 30 warm replies
per Otter configuration. Note the device, OS, delays, peak and post-exit
memory, thermal changes or termination. Capture readings before quitting.
Use Instruments on the device for energy and allocations; the gauge and
simulator results cannot establish battery cost. The recorder should never
instantiate an engine or speech service. If resources are constrained,
compare Off with Live before changing the model or gameplay.

## Local validation

Use Xcode 27.3 and a local checkout with the tablebases provisioned. From the
CNF repository, for example:

```sh
xcodebuild -workspace ChessNotationFluency.xcworkspace -scheme PlayAndRecord \
  -destination 'platform=macOS,arch=arm64' -configuration Debug \
  -derivedDataPath .build/play-record -parallel-testing-enabled NO \
  -only-testing:PlayAndRecordTests CODE_SIGN_IDENTITY=- test

xcodebuild -workspace ChessNotationFluency.xcworkspace -scheme PlayAndRecord \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -configuration Debug \
  -derivedDataPath .build/play-record -parallel-testing-enabled NO test
```

Repeat for a representative iPad. The unit host uses temporary game stores.
Debug simulator UI tests supply a per-run UUID for a temporary slot. Arasan
uses process-wide engine state: serialize tests, and drain a cancelled search
before reusing the wrapper. The macOS-only `MeasurementTests` exercise a
repeatable 32-position line and ten load/unload cycles. Run each method
separately with `-only-testing:PlayAndRecordTests/MeasurementTests/<method>`
and a distinct `-resultBundlePath` for isolated peaks; see the text attachment
in each result. This harness times the adapters, not a human-paced game.

Inspect the actual product for the [two model digests](PlayAndRecordArchitecture.md#model-delivery),
arm64 runtime, one ChessCore identity, Mac sandbox, supported orientations
and absence of production iCloud entitlements. Verify fresh builds for
`generic/platform=iOS` with signing disabled before the owner signs and
runs on hardware. Follow [Validation.md](Validation.md) separately for the
training app. The all-catalog audit belongs to practice, not this host.
