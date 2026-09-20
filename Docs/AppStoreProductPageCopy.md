# App Store Product Page Copy

Status: Owner-approved on September 18, 2026 and saved in App Store Connect on
September 19, 2026 for both version `1.0` platform records and the Full Game
Library. The records remain unsubmitted for public App Review.

This package implements the approved product positioning for the English (U.S.)
version 1.0 product page. It keeps Chess Notation Fluency in Apple's Education
category and presents it as a serious skill-learning tool rather than an
entertainment game.

## Shared App Information

### Name

`Chess Notation Fluency`

Limit: 30 characters. Proposed value: 22 characters.

### Subtitle

`Learn SAN through real games`

Limit: 30 characters. Proposed value: 28 characters.

This avoids merely repeating the app name while adding the recognized `SAN`
term and the real-game practice distinction.

### Categories

- Primary: `Education`
- Secondary: `Sports`

Apple defines Education as an interactive learning experience for a specific
skill, which precisely describes the app. Sports is a better secondary fit
than Games because this product teaches a chess skill and does not provide an
opponent, engine, or entertainment-game loop. The Mac target already declares
`public.app-category.education`, matching the proposed primary category.

If owner preference favors placement in the Games tab over the serious
learning-tool identity, `Games` with the `Board` subcategory is a defensible
alternative secondary category, but it is not the recommendation.

### Copyright

Proposed value: `2026 Mark Harris`

App Store Connect adds the copyright symbol. Confirm the exact legal
rights-holder spelling before entry.

### URLs

- Marketing URL: `https://www.marktharris.com/apps/chess-notation-fluency/`
- Support URL: `https://www.marktharris.com/apps/chess-notation-fluency/support/`
- Privacy Policy URL:
  `https://www.marktharris.com/apps/chess-notation-fluency/privacy/`

The Marketing URL is optional. The Support and Privacy Policy URLs are
required and already match the application's published links and privacy
record.

## Platform Version Copy

Use the same copy for iOS/iPadOS and macOS unless App Store Connect exposes a
platform-specific field that benefits from a small grammatical adaptation.

### Promotional Text

Limit: 170 characters. Proposed value: 151 characters.

> See a move and write its notation. Read notation and play the move. Build real fluency through short practice sessions drawn from complete chess games.

This text avoids a fixed price and can be updated without submitting a new app
version.

### Description

Limit: 4,000 characters. Plain text only.

> Make chess notation feel natural.
>
> Chess Notation Fluency helps you read and write Standard Algebraic Notation (SAN) through focused practice with real game sequences.
>
> TRAIN IN BOTH DIRECTIONS
>
> • Watch a move on the board, then enter its notation.
> • Read a notation prompt, then play the move.
> • Use Mixed practice to alternate naturally between the two skills.
>
> PRACTICE YOUR WAY
>
> Choose White or Black, type answers or use multiple choice, begin in the opening, middlegame, or endgame, and select a quick session or a complete game. Exercises retain the surrounding moves so you practice notation in context—not as isolated flash cards.
>
> LEARN FROM YOUR RESULTS
>
> Track first-try accuracy, attempts, response time, revealed answers, notation features, mistake patterns, and recent sessions.
>
> START FREE. EXPAND ONCE.
>
> Every practice mode works with two included starter games. An optional one-time Full Game Library purchase unlocks 5,000 curated games for offline practice and lets you import your own PGN games. One purchase unlocks the library on iPhone, iPad, and Mac and supports Family Sharing. There are no subscriptions or ads.
>
> PRIVATE AND AVAILABLE
>
> Practice history and imported games stay in app-managed storage and synchronize through your private iCloud storage when available. Downloaded content works offline. Chess Notation Fluency has no developer account system and collects no personal data.
>
> Available on iPhone, iPad, and Mac.

The description deliberately says `one-time purchase` rather than embedding a
United States price that may differ by storefront or change later.

### Keywords

Limit: 100 bytes. Proposed value: 98 ASCII bytes.

`algebraic,learn,training,practice,board,PGN,scoresheet,tournament,opening,middlegame,endgame,study`

The keywords do not repeat `Chess Notation Fluency`, `SAN`, or the developer
name because those terms are already indexed through the app name and subtitle.
They do not name competing apps or companies.

### What's New

Omit for version 1.0. Apple does not expose this field for an app's first
version.

## Full Game Library Copy

### Display Name

`Full Game Library`

Limit: 30 characters. This is the existing customer-facing and reference name.

### Description

Limit: 45 characters. Proposed value: 34 characters.

`Unlock 5,000 games and PGN import.`

Do not include a fixed price. App Store and StoreKit supply the localized
purchase price.

## App Review Notes

The following notes are not customer-visible:

> Chess Notation Fluency is a notation-practice app. It does not require a developer account or sign-in.
>
> All practice directions and answer methods work with the two included starter games. The Full Game Library is a non-consumable in-app purchase that unlocks the complete offline catalog of 5,000 games and Import PGN on iPhone, iPad, and Mac.
>
> To review the purchase, open Settings and choose Unlock Full Game Library, or open Library and use the unlock action. After a successful Sandbox purchase, Settings reports that the Full Game Library is available, Library contains 5,000 bundled games, and Import PGN is enabled. Restore Purchases remains available in Settings.
>
> To review PGN import after unlocking, open Library and choose Import PGN. On iPhone and iPad, paste PGN text. On Mac, paste text or choose a `.pgn` file. The importer validates the complete game before saving it.
>
> Optional sample PGN:
>
> [Event "App Review"]
> [Result "1-0"]
>
> 1. e4 e5 2. Bc4 Nc6 3. Qh5 Nf6 4. Qxf7# 1-0
>
> Practice history and imported games use the user's private iCloud document storage when available and private local storage otherwise. The app has no advertising, analytics, developer backend, or developer account system.

App Review contact details remain in App Store Connect and should not be copied
into source control. No review username or password is required because the app
has no login.

## Preview And Screenshot Disclosure

The primary preview will demonstrate Mixed practice using one of the two
starter games. Therefore the depicted practice experience is available without
purchase. Any screenshot that shows the 5,000-game catalog or Import PGN must
clearly state that the Full Game Library is an optional one-time purchase.

Do not display a fixed price in a preview, screenshot caption, description, or
promotional text.

## Owner Approval

The owner approved this copy package on September 18, 2026, including:

1. Subtitle: `Learn SAN through real games`.
2. Education as the primary category and Sports as the secondary category.
3. Copyright: `2026 Mark Harris`.
4. The description tone and `START FREE. EXPAND ONCE.` heading.
5. The keyword set.
6. The Full Game Library description.
7. The App Review notes and included sample PGN.
8. Explicit public-description language that one purchase unlocks the library
   across iPhone, iPad, and Mac and supports Family Sharing.

## Apple References

- [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)
- [Categories and Discoverability](https://developer.apple.com/app-store/categories/)
- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
