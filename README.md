# Cookle

Cookle is a SwiftUI recipe manager that lets you collect dishes, log your cooking
history, and surface what to make next. The app ships on the App Store and this
repository contains the full iOS project together with its shared Swift package.

[Available on the App Store](https://apps.apple.com/app/id6483363226)

## Branches and release review

Use `develop` for daily development. Keep agent review and the documented
verification checks in the daily workflow. `main` tracks the released baseline.
Before shipping, review `main...develop` and record the exact candidate commit.
After publication, merge that released commit into `main`; do not include later
work added to `develop`. Preserve commit ancestry so the next release comparison
starts from the previous released candidate.

## Features

- Personal recipe database backed by SwiftData models for names, photos,
  ingredients, steps, categories, servings, timings, and notes.
- Tap Add Recipe to open the editor directly. On iOS 26 and later, use
  Recipe Tools in the editor. Press and hold a standalone Add Recipe button
  for shortcuts to import or generate a recipe draft.
- Cooking diary that organizes breakfasts, lunches, and dinners per day so you
  can reflect on what you prepared.
- Dedicated photo gallery that separates imported images from Image Playground
  creations while preserving stored photo assets even after they are unlinked
  from recipes.
- Share individual photos or drag them from the photo collection, recipe photo
  strip, and photo detail surfaces. The outgoing PNG preserves orientation and
  transparency while omitting source metadata. See
  [content sharing](Designs/Architecture/content-sharing.md) for transfer boundaries.
- Ingredient and category tag management with search and filtering to keep large
  collections tidy.
- Full-text search across recipe names, ingredients, and categories with smart
  handling of short and long queries.
- Copy or share readable Recipe content from Recipe actions or a list context
  menu. Text includes ordered ingredients and steps, servings, cooking time,
  categories, and notes with any source links; photos and cooking history are
  omitted. Recipe-link sharing remains a separate action.
- Share selected text to Cookle to preview a recipe automatically on device.
  Choose Create to save and return to the source app, or Edit to adjust the
  draft first. See [Content sharing](Designs/Architecture/content-sharing.md).
- Paste ordinary text, including output from an external AI, into Import from
  Text. Text, photo, and website extraction use the ordinary unsaved form, with
  replacement review and undo. The source text remains selectable in that form
  until it closes, including after cancelling assistance. See
  [Recipe text workflows](Designs/Architecture/recipe-text-workflows.md) for
  availability, review, and data boundaries.
- Turn on Simple Appearance in Settings to use native list grouping, quieter
  headings, and text buttons. The choice stays on this device. Turn it off
  to restore the original layouts.
- Optional subscription-gated iCloud sync with a saved choice in Settings.
  Configuration changes apply at the next process launch; the current session
  keeps its existing configuration.
- App Shortcuts and App Intents for opening the app, running searches, showing
  the last or a random recipe, and creating diary entries.
- Image Playground integration (iOS 18.1+) to generate dish photos from recipe
  content.
- In the main app, recipe import and creative drafts can run on device (iOS 26+)
  or through Apple's Private Cloud Compute (PCC, iOS 27+) on supported devices.
  Import opens with this device selected, including its deterministic fallback.
  Generation prefers usable PCC, or the on-device model when it is usable.
  Each form keeps the choice only while open. Supported but unavailable methods
  remain visible with their reason and cannot be newly selected. If the chosen
  method becomes unavailable, input and the selection stay intact until an
  explicit change or retry after recovery. Only submitting starts processing.
  PCC requires internet and available quota.
  The ordinary editor identifies the generation method until the draft is saved.
  Create or Update saves the reviewed draft. Manual entry remains available.
  Debug and Release builds declare the main app's PCC entitlement. Device
  builds using PCC require matching provisioning and signing.
  AI creation is a secondary option in Add Recipe and Recipe Tools, with a
  persistent notice before generation. Requests may fail despite available
  status, and generated ingredients, amounts, steps, heating and storage
  instructions require review. Generation instructions prioritize food safety
  over unsafe timing or storage requests. The feature does not occupy a tab.
- Plan a Meal is available only in Recipe Tools in the recipe editor.
  The temporary conversation can revisit a meal logged together, suggest a
  fresh menu, or pair a favorite main with a new side.
  With “Use My Recipes and Diary” enabled, the planner can draw on selected
  saved recipe names, ingredients, servings and cooking times, plus recent meal
  groupings. Opening a matching saved dish records a recipe view and shows
  its ingredients, steps and the action to add it to today’s diary.
  A named suggestion can open an editable request for just that dish. The toolbar
  also accepts a dish name directly.
  New conversations prefer PCC on iOS 27 when the model is available and its
  quota has not been reached, otherwise a usable on-device method. With no
  usable method, Send is unavailable and the composer explains why. A change
  in model availability does not silently switch destinations, erase entered
  text, or reset the conversation. The cook can explicitly change to a usable
  method before sending. Sending with PCC shares the
  conversation, new message and any selected library facts. Turning library
  access off excludes fresh records from the next request. Earlier replies
  remain part of the conversation. A new draft starts with the selected model
  and an editable request. See the
  [meal planning evaluation](Designs/Plans/meal-planning-evaluation.md).
- Google Mobile Ads monetization and StoreKit-based subscriptions configured
  through MHPlatform runtime defaults.
- Remote configuration fetch that can require users to update before continuing,
  keeping deployed binaries aligned with server rules.
- Settings opens from the leading toolbar button in Diary, including existing
  Settings deep links.
- The tabs are Diary, Recipe, Photo, and a dedicated Search tab, independently
  of AI availability. Settings remains in Diary's leading toolbar.
- The AI creation modal collects preferences in a local list. A standard
  multiline text field in a bottom safe-area bar accepts preferences directly,
  with a separate circular Add button. The input follows the software keyboard and retains
  pending text while the modal is open. Preferences can be deleted or edited
  together. Creating a draft runs the selected model and applies the result to the
  ordinary unsaved recipe editor. Pending text must be added before creating
  a draft. Cancelling generation discards a late result; failed requests keep
  the entered preferences available in the modal for an explicit retry.
- Settings > Advanced > Debug exposes read-only state in every build. DEBUG adds
  guarded developer tools and a separate, unsynced local store with initial
  samples. See [Debug capabilities](Designs/Architecture/debug-capabilities.md).

Recipe suggestions adapt to the first independent app open in each meal window
(before 11:00, 11:00-16:00, and from 16:00). The last 14 local dates are kept in one
device-local preference value. A meal needs at least two observed days and at
least half of the independent-use days. The notification time is the median
minus 30 minutes, rounded down to :00 or :30; a median before 00:30 produces
a notification at 23:30 the preceding day. Notification opens do not train the
time, but renew that meal's 14-day activity limit. Suggestions are capped at
one per meal and three per day.

Choose Off, At a set time (one suggestion per day), or Adaptive. New installations
prefer Adaptive; upgrades preserve Off or the existing fixed hour and minute.
The choice is separate from iOS permission. When permission is unavailable, the
choice is kept and disabled until permission is granted. Fixed mode also learns
meal times; Off records no usage. Adaptive schedules nothing until enough history
exists. Opening a meal window skips its remaining adaptive suggestion that day;
mode and time changes replace managed requests within the existing 14-day horizon.

## Project structure

- `Cookle/` – main SwiftUI application target with feature-based sources,
  platform wiring, remote-configuration adapters, and target configuration.
  App entry code lives in `Sources/App`, product surfaces live in
  `Sources/Features`, Apple-framework glue lives in `Sources/Platform`, and
  reusable target-local UI lives in `Sources/SharedUI`.
- `CookleLibrary/` – shared Swift package that exposes SwiftData models,
  Operations facades, predicates, migrations, and utilities used by the app and
  intents. Source and tests are organized by capability.
- `Widgets/` – home-screen widget extension target built on top of
  `CookleLibrary`.
- `Watch/` – watch companion for reading recently opened recipes.
- `MHPlatform` – shared app-runtime package family. The `Cookle` app
  intentionally adopts the default `MHPlatform` umbrella surface, while
  `CookleLibrary` stays on `MHPlatformCore` for core-safe shared logic.
- `MHUI` / `MHDesign` – shared presentation package family. `Cookle` adopts
  full MHUI for its root theme and selected presentation primitives, with
  existing metrics accessed through the MHDesign re-export. Product-specific
  screen composition stays in the app target.
- `Designs/Architecture/` – current architecture rules and placement guidance.
- `Designs/Decisions/` – architecture decision records that capture why major
  design choices were made.
- `Designs/Overviews/` – current project snapshot and product overview.
- `CookleLibrary/Tests/Default/` – package tests for public Operations contracts,
  reusable utilities, preferences, photo sources, and shared sub-object logic.
- `ci_scripts/` – Xcode Cloud setup and local repository checks.

## Technology stack

- Swift 6 toolchain with Xcode 27 or later, JSON project configuration, and a
  minimum deployment target of iOS 18.0.
- SwiftUI for all user interfaces, including adaptive tab navigation and preview
  infrastructure.
- SwiftData for persistence, schema migrations, and model container previews
  shared between the app and App Intents.
- AppIntents for Shortcuts support and automation workflows built on top of
  SwiftData entities.
- MHPlatform 1.x using the current consumer boundaries: the `Cookle` app target
  stays on the default `MHPlatform` umbrella, `CookleLibrary` stays on
  `MHPlatformCore`, and the repository keeps MHPlatform on the
  `1.26.0..<2.0.0` range for consent-managed ads, native ad layouts, the
  synchronous preference registry, and shared remote-update evaluation.
- MHUI `2.7.0..<3.0.0` through the full `MHUI` product. The main app applies
  the neutral standard root theme and its native appearance once, keeping
  Cookle's orange accent app-owned as the native control tint. By default,
  product collections and editors use MHUI content List/Form presentation,
  recipe/diary/photo screens use stack composition, and settings and
  diagnostics keep native grouping and row geometry with MHUI's themed canvas
  and row surfaces. The Settings sidebar keeps native row backgrounds so
  selected navigation links retain the system's text/background contrast.
  Content lists normally retain native backgrounds and selection.
  Simple Appearance applies MHUI's plain presentation at the scene root
  with the same accent and native appearance configuration. Expanded split
  sidebars with explicit native backgrounds preserve system materials.
  Content actions keep MHUI's non-glass default; any floating action opts into
  Liquid Glass only at its bounded control layer. See the
  [screen rollout record](Designs/Plans/mhui-app-rollout.md) for presentation
  exceptions and verification coverage.
- Cookle does not keep a generic utility package dependency. Small app-owned
  helper behavior stays local, while generic utilities and thin host-app
  presentation shortcuts remain outside MHUI.
- MHPlatform-managed StoreKit, Google Mobile Ads, and license presentation
  delivered through Swift Package Manager.

## Architecture rules

SwiftUI views and App Intents send commands through the app's workflow
services. `CookleLibrary` Operations own the shared mutation and report its
effects. The app interprets those effects to refresh widgets, reschedule
notifications, or request a review. Widgets and App Intents also use the
library's queries and route vocabulary.

- [Architecture guide](Designs/Architecture/ARCHITECTURE_GUIDE.md) covers
  target boundaries, [live SwiftData reads](Designs/Architecture/ARCHITECTURE_GUIDE.md#live-app-data-flow),
  and [mutation effects](Designs/Architecture/ARCHITECTURE_GUIDE.md#mutationoutcome-contract).
- [Shared service design](Designs/Architecture/shared-service-design.md) explains
  where a new feature's logic belongs. The [decision records](Designs/Decisions)
  explain the reasoning behind these boundaries.
- [Deletion policy](Designs/Overviews/cookle-data-deletion-policy-audit.md)
  covers the effect of deleting each kind of persisted record.
- [Platform defaults and navigation](Designs/Architecture/platform-defaults-and-navigation-review.md)
  and [iPhone Duo adaptation](Designs/Architecture/iphone-duo-adaptation.md)
  cover platform-specific presentation decisions.

## Data model overview

CookleLibrary defines all persisted entities so the app, intents, and previews
share the same schema.

- `Recipe` stores the core cooking data, maintains relationships to photos,
  ingredients, categories, diaries, and tracks timestamps for sync logic.
- `Diary` captures a specific day along with ordered `DiaryObject` children that
  tag meals as breakfast, lunch, or dinner.
- `Photo` stores binary image data, the capture source, and reverse links to the
  recipes using it, enabling shared galleries.
- `Category` and `Ingredient` models act as tags for recipes, and provide
  predicates for filtering and App Intent queries.
- `DiaryObject`, `PhotoObject`, and `IngredientObject` are parent-owned
  structural rows, while `Recipe`, `Diary`, `Photo`, `Category`, and
  `Ingredient` are the main persisted root or shared records.
- The schema is versioned through `CookleMigrationPlan`, making room for future
  migrations without data loss.

## App Shortcuts and automation

Cookle exposes several intents so users can automate their workflows.

- `CookleShortcuts` registers the app shortcuts and updates model containers
  based on the current iCloud setting.
- Recipe intents cover open, create, update, delete, search, last-opened, and
  random suggestions, with mutations routed through `RecipeActionService`.
- Diary intents cover create, update, delete, add-to-today, and show flows, and
  use `DiaryActionService` for shared command handling.
- Tag rename intents wrap `TagActionService`. Category delete now uses the same
  shared action flow as the product UI, and ingredient delete now succeeds only
  when the ingredient is unused.
- Photo delete is exposed only from photo-centric UI, and it discloses how many
  linked recipe photo rows will be removed before deleting the asset.
- Settings and navigation intents open the same route-based destinations used by
  deep links and widgets.
- On iOS 26.0 and later, recipe inference uses Foundation Models when available
  and can use deterministic extraction when the selected on-device model is
  unavailable. The Infer Recipe shortcut processes text locally. A separate
  Infer Recipe with Private Cloud Compute action is available on iOS 27 or later.

## Deep links

Cookle uses a route-based deep-link system shared by the app and widgets.

- Custom scheme: `cookle://...`
- Universal Links: `https://muhiro12.github.io/Cookle/...`

Supported routes:

- `home`
- `diary`
- `diary/YYYY-MM-DD`
- `recipe`
- `recipe?id=<base64PersistentIdentifier>`
- `photo`
- `photo?id=<base64PersistentIdentifier>`
- `tag/category`
- `tag/category?id=<base64PersistentIdentifier>`
- `tag/ingredient`
- `tag/ingredient?id=<base64PersistentIdentifier>`
- `search`
- `search?q=<query>`
- `settings`
- `settings/subscription`
- `settings/notifications`
- `settings/license`
- `settings/announcements`
- `settings/announcements?id=<announcementID>`

Legacy widget URLs such as `cookle://widget/diary` are no longer supported.
Universal Links require Apple App Site Association (AASA) deployment for
`muhiro12.github.io`.

## Monetization, sync, and configuration

- A StoreKit subscription unlocks premium features such as iCloud sync, and the
  app observes the runtime's verified entitlement state independently of product
  catalog metadata. Unknown state preserves existing preferences; active state
  updates access without changing the saved iCloud choice. Purchase, restore,
  and renewal never opt into sync or override an explicit Off choice.
- After a verified subscription becomes active, Settings returns from the
  paywall. Pending and cancelled purchases leave the paywall available.
- Startup configures the same production store using the saved iCloud choice
  AND last resolved subscription access. The ready container remains fixed for
  the process, including across foreground resumes, preference changes, and
  subscription lapses. A later entitlement result affects the next launch.
- Settings separates the saved choice from the current session configuration
  and explains pending On/Off changes. During a lapse, a saved On can be turned
  Off; enabling requires access. Off and expiry do not immediately stop a
  session already configured for sync. These paths do not delete or copy records.
  Account guidance does not imply that remote devices have caught up. Startup
  failure still offers retry or opening without iCloud before a store is ready.
  See [subscription and iCloud](Designs/Architecture/subscription-and-icloud.md).
- Settings guards bulk deletion and other destructive actions behind
  confirmation dialogs.
- Cookle reads its shared configuration from
  [MHAppConfig](https://raw.githubusercontent.com/muhiro12/MHAppConfig/main/cookle/app.json).
  MHPlatform requires `schemaVersion: 1` in both the envelope and
  `features.remoteUpdate`. The policy revision changes only when the policy changes.
  The initial revision has no minimum version or scheduled requirement.
  MHPlatform owns decoding, immutable revisions, retained evidence, and
  identity-validated publication checks in the Japanese storefront. Startup and
  foreground transitions restore and refresh the same controller used by the
  app and shortcuts. The first headless mutation also restores cached evidence.
- Cookle also reads `features.announcements` from that request on launch and
  foreground refresh. Settings > Announcements lists current notices in publication
  order. The Diary settings button and the Announcements row show the unread count.
  Displaying a notice's body marks its ID as read on this device. Published notices
  remain available to reread. A validated publication removes withdrawn IDs from
  read history. Failed requests, invalid sections and presentation filters preserve it.
  Language, installed version and publication windows determine which notices appear.
  Visibility is checked every minute. Schedule notices for at least a full minute.
  The in-memory feed expires 24 hours after its original fetch. An empty, removed,
  or invalid section clears displayed notices on refresh.
  Announcement notifications are on by default and can be turned off independently
  of recipe suggestions. All visible unread notices are eligible once the user
  allows notifications in iOS. Keep the same ID when editing a notice.
  When the user leaves unread notices, Cookle schedules one quiet local reminder
  for 23 hours after that departure. Returning to Cookle cancels the reservation.
  Each departure starts a new interval for notices still eligible at delivery,
  including the publication window and the 24-hour feed freshness limit.
  Each ID is eligible for one reminder per device. Tapping opens the notice
  for a single ID or the announcements list for multiple IDs.
  A device must first fetch the publication while Cookle is running.
  To publish or withdraw a notice after release, update the announcement
  section of `cookle/app.json` in MHAppConfig. Keep the update policy revision
  when editing only notices. See the
  [publication format and validation steps](https://github.com/muhiro12/MHPlatform/blob/1.26.0/Designs/Architecture/announcements.md#publication-format).
- A confirmed required update blocks user-data mutations, including imports,
  replacement, and deletion. The update notice can be dismissed to keep reading
  and exporting. Missing, expired, or unavailable evidence allows offline editing;
  a failed refresh does not erase a still-valid confirmed requirement.
  Preview and capture assemblies do not fetch or enforce remote configuration.
- Scheduled requirements use `effectiveAt` and optional `endsAt`, with the
  strictest active minimum taking effect. A higher revision with explicit
  `requirement: null` and `scheduledRequirements: []` cancels all requirements.
  Standard retained policy and publication evidence expire after 30 days and
  24 hours respectively; successful validated requests renew them, local reads
  do not. These are evidence lifetimes, not a deadline for publishing new config.
  The legacy `.config.json` and 72-hour helper remain for older readers; the new
  endpoint does not impose that legacy activation-window limit.
- Root lifecycle tasks refresh remote configuration, notification schedules,
  and pending routes during launch and foreground re-entry. Subscription changes
  update local preferences as soon as the runtime publishes a resolved state.
- Google Mobile Ads native placements are embedded through the shared runtime so
  ad units can be refreshed from a single place. Placements choose an
  `MHNativeAdLayout` (`.compact` in lists, `.media` on recipe detail), take the
  available width at their natural height, and omit the whole section when the
  cached subscription or the runtime's `canDisplayAds` suppresses ads.
- The live runtime opts into MHPlatform's consent-managed ads. After premium
  status resolves as inactive, Google's User Messaging Platform refreshes
  consent each session and presents a form only when required. The runtime uses
  the SDK's latest ad-request eligibility, including its previous-session state
  while the update runs, and suppresses ads when premium becomes active.
  Settings shows Privacy Options when the platform requires that entry point
  and prevents overlapping presentations. Rejecting personalized advertising
  does not itself determine whether the SDK permits an ad request.

## Getting started

1. Clone the repository and open the workspace directory.
2. Open `Cookle.xcodeproj` in Xcode 27 or later and select the **Cookle**
   scheme.
3. Build and run on an iOS 18 simulator or device.

The bundle stores its configuration in `project.xcproj`. Xcode 27.2 or later is
needed to convert formats. The current project has also been checked with
Xcode 27.2 RC (`27B48`), including its native canonical formatter and a consumer
build. The project-format reader minimum remains Xcode 27. See the
[migration and rollback record](Designs/Plans/xcode-json-migration.md) for
compatibility, tooling changes, and qualification limits.

**Cookle Debug** installs separately. Sign the app as
`com.muhiro12.Cookle.Debug` and its companions with the suffixes
`.Widgets`, `.ShareExtension`, and `.Watch`. Provision
`group.com.muhiro12.Cookle.Debug` for the iOS app and both extensions.
Launch the app once before testing widgets or sharing. Debug links use
`cookle-debug://` with the same routes as Release. See
[Debug capabilities](Designs/Architecture/debug-capabilities.md).

The monetization identifiers live in
`Cookle/Sources/Platform/CookleMonetizationConfiguration.swift`. They
are source-controlled production identifiers, not local-only credentials.
The AdMob application identifier lives in `Cookle/Configurations/Info.plist`.
Create and publish the applicable Privacy & messaging forms for that Cookle
application in AdMob; integrating UMP alone does not configure those forms.
See [Google's UMP setup guide](https://developers.google.com/admob/ios/privacy).
For Simulator region checks, Debug builds accept
`COOKLE_ADS_CONSENT_DEBUG_GEOGRAPHY=eea`, `regulatedUSState`, or `other`.
Debug uses Google's sample application identifier in `Info-Debug.plist`.
Validate the production account configuration separately with Release.

## Testing

Choose evidence for the changed boundary; library tests, consumer builds,
retained rules, and runtime checks prove different things. Discover current
schemes and destinations from the project rather than assuming a saved selection.
Before switching Xcode selection, record it. After verification, stop runs and
interaction sessions started for the check, restore the original scheme, then
rediscover and restore its destination. Report any restoration failure.

- Run the complete `CookleLibrary` test plan for ordinary regression checks.
  It contains all `CookleLibraryTests` and requires zero raw warnings.
- Run the complete `CookleSchemaResearch` plan for the synthetic future-store
  observations and the V2-to-V1 downgrade case in `CookleSchemaResearchTests`.
  Run it initially and again when the declared schema, storage, model,
  dependency, or fixture inputs change, or
  when Xcode, Swift, the Simulator SDK, or the test runtime changes.
  The input scope is recorded in `ci_scripts/schema_research.json`.
  Preserve its raw logs, diagnostic counts, native results, and assertion meaning.
  A passing observation characterizes possible data loss; it does not prove safety.
  See the [store upgrade paths](Designs/Overviews/cookle-store-upgrade-paths.md#6-synthetic-downgrade-exposes-a-data-loss-risk)
  before publishing a schema change.
- `Cookle`, `Widgets`, and App Intents are verified through app builds plus
  shared-library tests instead of a separate app unit test target.
- Use the Xcode-native integration available in the agent environment for
  Apple build, test, run, Simulator, runtime-log, Preview, live UI, and
  screenshot evidence.
- For app compile checks, use its build capability with project
  `Cookle.xcodeproj`, scheme `Cookle`, and a discovered iOS Simulator
  destination.
- For shared-library tests, use its test capability with the `CookleLibrary`
  scheme, explicitly selecting the required test plan, and a compatible discovered
  destination.
- If native package-test execution emits an incompatible SDK sysroot warning,
  use the official CLI fallback with `env -u SDKROOT xcrun xcodebuild`, the same
  project/scheme, explicit test plan, and discovered Simulator destination.
  Let the destination select its SDK; do not override every embedded target's SDK.
  For the `CookleLibrary` and `CookleSchemaResearch` plans only, pass
  `LM_SKIP_METADATA_EXTRACTION=YES`: these library/test targets implement no App
  Intents and require no metadata extraction. This omits an irrelevant task using
  [Apple's build setting](https://github.com/swiftlang/swift-build/blob/main/Sources/SWBApplePlatform/AppIntentsMetadataTaskProducer.swift),
  without filtering warnings or adding a dummy framework dependency. Reassess
  this scope if those targets adopt App Intents. Keep extraction enabled for
  normal `Cookle` builds and its real App Intents.
- For public `CookleLibrary` APIs, `*Operations`, shared wire contracts,
  SwiftData schema, or adapter-facing changes, also build the `Cookle` consumer.
- For widget changes, build the `Widgets` scheme with a discovered iOS
  Simulator destination.
- For Watch builds and previews, use the shared `Watch` scheme and a
  discovered watchOS Simulator destination. Verify paired delivery separately.
  Watch product linkage changes also require a `Cookle` embedding-target build.
- For runtime or UI-sensitive checks, add a targeted run, runtime-log review,
  Preview rendering when appropriate, and live UI or screenshot evidence.
- For changes to a static boundary, run the
  [repository checks](#continuous-integration).

### Investigating Settings hangs on a test device

In TestFlight and App Store builds, open **Settings → Advanced → Debug → Diagnostics**.
After an unexpected quit, open Diagnostics on the first relaunch to review and
share the preceding session. Cookle records Settings milestones, foreground
main-actor delays observed after Settings appears, and warnings by default. Enable **Diagnostic Mode**
before repeating a problem to capture more events. Each Settings milestone records
the mode active at the time. With the mode enabled, the appearance event also
records the sheet’s horizontal size class. The attachment contains
the previewed report, including the latest crash and hang stacks when supplied
by MetricKit. Cookle keeps the report on the device until the user shares it.

If the hang prevents access to Diagnostics, you can capture a trace on an
iPhone set up for development. Enable **Settings → Developer → Hang Detection**
before using a TestFlight or development build. If Cookle stops
responding, open the hang notification and share the report. Note the build
number, local time, and whether Settings was already visible when input stopped.
The report can capture a stall even when Cookle later recovers.
See [Improving app responsiveness](https://developer.apple.com/documentation/xcode/improving-app-responsiveness).

For a connected reproduction, start streaming the iPhone in Console on the
Mac. Filter by subsystem `com.muhiro12.Cookle` (or
`com.muhiro12.Cookle.Debug` for development) and category
`SettingsPresentation`. The entries mark the presentation request, the sheet's
SwiftUI appearance, activation of the close button, and completed dismissal.
Compare their timestamps with the main-thread stack in the hang report.
A swipe dismissal skips the close-button entry.

### Local subscription integration checks

Use the shared `Cookle StoreKit` scheme on a Cookle Simulator to exercise the
standard runtime with `CookleLibrary/Tests/StoreKit/Cookle.storekit`. The catalog
uses Cookle's configured product and group identifiers with a synthetic test
price. This scheme sets `COOKLE_LOCAL_STOREKIT=1` alongside the local catalog.
Ordinary Debug launches skip StoreKit. Release uses the App Store environment.

- With no active local transaction, open Settings > Subscription, cancel a
  purchase, and confirm the paywall remains available.
- Complete a local purchase and confirm Settings returns from the paywall
  without restarting the app. Settings > Advanced > Debug > Status should show
  an active subscription. DEBUG uses local development data and hides the iCloud
  control; verify that control separately in a Release build.
- Exercise Restore Purchases and distinguish an already-active no-op from a
  restore that actually recovers missing access. Use Xcode's transaction manager
  for pending approval, failed purchases, expiration, and revocation when available.
- Confirm unknown or failed verification does not overwrite verified access,
  and subscription lapses preserve the saved iCloud choice. Shared policy tests
  cover choice retention and next-launch selection; they do not prove
  StoreKit transaction delivery or cloud convergence.

Keep native UI results separate from source and unit-test evidence. Local
StoreKit testing does not replace Sandbox purchase/restore or physical-device
iCloud qualification. Active entitlement is state, not a new-purchase event;
Cookle owns navigation and sync policy. See
[MHPlatform #23](https://github.com/muhiro12/MHPlatform/issues/23) for the standard
integration investigation.

## Continuous integration

Follow existing Swift source style and the repository SwiftLint configuration.
Markdown follows the [markdownlint rules](https://github.com/DavidAnson/markdownlint/blob/main/doc/Rules.md).

Xcode Cloud runs formal builds, tests, and archives. Its post-clone hook
(`ci_scripts/ci_post_clone.sh`) configures Xcode's package plugin validation.
Local checks use the SwiftLint binary supplied by the project's
`SimplyDanny/SwiftLintPlugins` package.

- Diagnose prerequisites with
  `bash ci_scripts/tasks/check_environment.sh --profile rules`.
- Apply SwiftLint fixes after Swift edits with
  `bash ci_scripts/tasks/format_swift.sh`.
- Run SwiftLint alone with `bash ci_scripts/tasks/lint_swift.sh`.
- Run SwiftLint and the static architecture checks with
  `bash ci_scripts/tasks/check_repository_rules.sh`.

For SwiftLint-only prerequisites, use the `swiftlint` profile. For Apple builds
and runtime checks, see [Testing](#testing). For release or UI-sensitive
changes, follow the [release UI smoke audit guide](Designs/Architecture/release-ui-smoke-audit.md).

## Build output layout

Cookle helper scripts may write disposable cache data under `.build/ci/shared/`.
Xcode-native build and test evidence is owned by the active integration. The
repository keeps `.build/ci/shared/DerivedData` as a compatibility DerivedData
location.

## Recording schema research

Capture the complete `CookleSchemaResearch` plan separately, without requesting
a clean-diagnostics QA record. After reviewing every raw warning/error candidate
against its exact passing assertion, preserve the observation with:

```sh
python3 ci_scripts/lib/schema_research.py record \
  --captured /path/to/research-capture \
  --review /path/to/diagnostic-review.json \
  --output /path/to/new-research-observation
```

The review binds each candidate to its raw line and hash, native test ID,
committed test source and hash, start/pass span, and contextual reason. The
observation retains the capture and native artifacts with `status: observed`
and `safety_proof: false`. Keep the observation directory private.

## Local MCP

The native Mac edition embeds a local, opt-in MCP server. It uses the
open application’s SwiftData store and App Intent/Operation contract;
see [Local MCP on Mac](Designs/Experiments/local-mcp.md) for the setup,
security boundary, and supported actions.

## Release operations

Use the shared Apogee CLI or its MCP server for [release operations](AppStore/README.md).
The root `apogee.json` identifies Cookle. No app target links Apogee.

## Screenshots

| iPhone | iPhone | iPhone |
| --- | --- | --- |
| ![iPhone screenshot showing recipe list](https://github.com/user-attachments/assets/d1d874c5-b2d9-4342-873e-7efdfa88e865) | ![iPhone screenshot showing recipe detail](https://github.com/user-attachments/assets/ae8f05e2-5fe6-4123-a049-f56799ccc759) | ![iPhone screenshot showing diary view](https://github.com/user-attachments/assets/ace07047-2005-4dd3-8dce-f3d694832e83) |

| iPad |
| --- |
| ![iPad screenshot showing recipe grid](https://github.com/user-attachments/assets/9fd3da4b-3739-4ac5-b581-48adbbbb7143) |
| ![iPad screenshot showing recipe detail](https://github.com/user-attachments/assets/1b5364d0-75a8-4f44-9fa4-0b529fdef5f5) |
| ![iPad screenshot showing diary view](https://github.com/user-attachments/assets/e1e6aac3-8563-4560-be5d-ef473bf63e10) |
