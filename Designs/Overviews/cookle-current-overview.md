# Cookle Product and Architecture Overview

Implementation snapshot based on the repository state on July 14, 2026.
The presentation adoption note below was updated on September 14, 2026.
Notification behavior and its preferences were updated on October 15, 2026,
and AI recipe drafts on October 25, 2026;
other sections retain their original snapshot scope.

## Purpose

This document summarizes Cookle's current user-facing functionality, internal
product scope, and architecture policy in one place.

Related audits:

- [Cookle Architecture Conformance Audit](cookle-architecture-conformance-audit.md)
- [Cookle Data Deletion Policy Audit](cookle-data-deletion-policy-audit.md)

The deletion-policy audit is also the source of truth for forward delete,
unlink, and orphan-handling decisions.

Cookle is an iOS recipe manager built with SwiftUI and SwiftData. The product
focus is personal cooking organization:

- Save and maintain a private recipe database.
- Plan or log meals by day.
- Reuse recipe metadata across search, widgets, notifications, and Shortcuts.
- Keep shared business logic reusable across the app, widgets, and App Intents.

## Product Snapshot

- Minimum deployment target: iOS 18.0
- Core stack: SwiftUI, SwiftData, App Intents
- Shared package: `CookleLibrary`
- Main app target: `Cookle`
- Widget extension target: `Widgets`
- Watch companion target: `Watch`
- Optional premium capabilities: iCloud sync and ad removal
- Remote configuration can require an app update before the main UI continues

## Presentation Adoption Update

The main app now links full MHUI 2.3 with the neutral standard theme and its
native appearance configured once at startup. Cookle keeps its orange accent,
which the root theme also supplies as native control tint. Recipe Detail and
Cooking name the recipe in the native navigation title. Recipe Detail leads
with its photo, compact facts, and cooking entry, followed by open-canvas
ingredient, step, category, note, and diary sections. Dates and secondary actions
close the page. The recipe content and operations remain the same. Recipe, tag,
and search collections, diary, tag, and photo details, and recipe, diary, and tag
editors use MHUI content List/Form presentation. Settings and diagnostics keep
native grouping
and row geometry on MHUI's themed canvas and row surfaces; the subscription host
leaves its MHPlatform-owned section without an added row surface. The Diary
landing, cooking, and photo grid use stack composition; detached editors use
input chrome.
Specialized media and system UI retain their native presentation. The
[rollout record](../Plans/mhui-app-rollout.md) separates implementation from
the runtime states and size/appearance combinations actually verified.
Ordinary content actions keep MHUI's non-glass default. A future floating
action opts into Liquid Glass only at that bounded control layer.
CookleLibrary remains presentation-free, and Widgets retains native WidgetKit
composition. Watch adoption is deferred after the MHUI 1.18 standard surface
failed a readability comparison. See
[ADR 0009](../Decisions/0009-adopt-full-mhui-in-main-app.md) and the
[companion evaluation](../Decisions/0010-evaluate-mhui-for-companion-surfaces.md).

## Main Navigation Model

Cookle uses adaptive tab navigation.

- Core tabs are `Diary`, `Recipe`, `Photo`, and a dedicated `Search` tab.
- Settings opens from Diary's leading toolbar and existing settings routes.
  AI recipe draft creation is available from recipe creation tools,
  rather than a tab.
- Ingredient and category tag browsing is opened from the search discovery
  sheet, which leads into the dedicated tag detail flow on both compact and
  regular-width layouts.
- `Debug` is available from `Settings > Advanced` in every build.
- Deep links, widgets, notifications, and App Intents all feed the same route
  system through `MHAppRoutePipeline`, so navigation behavior is shared across
  entry points.

## Functional Scope

### Recipe Management

- Create recipes with:
  - name
  - ordered photos
  - serving size
  - cooking time
  - ordered ingredients with amounts
  - ordered steps
  - categories
  - free-form note
- Edit existing recipes with the same form model.
- Duplicate an existing recipe into a new draft.
- On supported systems and devices, Add Recipe and Recipe Tools offer
  on-device or Private Cloud Compute (PCC) recipe draft creation. A visible notice explains request failures and
  potentially incomplete or inaccurate drafts before generation, including
  reviewing quantities, heating, and storage instructions before cooking.
  Preferences are collected in a modal, and the generated draft is applied to
  the ordinary editor for explicit review and saving. Text import remains a
  separate extraction flow that starts on this device. New generation requests
  prefer available PCC within quota, then an available on-device model.
  If neither is usable, the form keeps the input until a method can be chosen.
  Each screen owns its choice until dismissal.
- Delete recipes from the detail screen, list context menus, or App Intents.
- Show recipe detail with:
  - photo gallery
  - serving size
  - cooking time
  - ingredients
  - steps
  - categories
  - note
  - related diaries
  - created and updated timestamps
- Keep the screen awake while a recipe detail view is open.
- Track the last opened recipe for widgets and Shortcuts.
- Offer inline ingredient and category suggestions while editing based on
  existing tags.
- Support bulk multiline entry for ingredients and steps.
- Validate recipe drafts before mutation:
  - recipe name is required
  - serving size and cooking time must parse as integers
  - full-width digits are normalized before numeric parsing
- Reuse existing `Ingredient`, `Category`, and identical `Photo` records instead
  of blindly duplicating them when possible.

### Recipe Text Inference

- On iOS 26.0 and later, the recipe form can infer structured recipe data from
  free-form text.
- The inference flow can import text from:
  - manual text entry
  - photo library OCR
  - camera OCR
- OCR is powered by Vision text recognition.
- Structured inference is powered by Foundation Models when available.
- If the selected on-device model is unavailable, Cookle can use heuristics to extract:
  - recipe name from the first non-empty line
  - serving size from simple `serves N` or `for N` patterns
  - cooking time from simple `N minutes` patterns

### Recipe Images

- Recipes can import photos from the system photo picker.
- On iOS 18.1 and later, recipes can generate images with Image Playground.
- If a recipe is created without a photo and Image Playground is supported,
  Cookle immediately offers to generate one.
- Generated images are stored as recipe photos and marked with the
  `imagePlayground` source.
- Imported photos are marked with the `photosPicker` source.

### Diary Management

- Create a diary for a specific date.
- Assign saved recipes to breakfast, lunch, and dinner sections.
- Add a free-form daily note.
- Update or delete an existing diary.
- Add a recipe directly to today's diary from an App Intent.
- Show diary detail with:
  - breakfast recipes
  - lunch recipes
  - dinner recipes
  - note
  - created timestamp
  - updated timestamp
- Group diary lists by year and month.
- Show diary labels with the date plus recipe photo thumbnails.

### Search

- The dedicated search screen uses the canonical shared recipe search service.
- The recipe list uses the same canonical shared browse/search semantics with
  shared sort modes.
- Search matches recipe names, ingredient tags, and category tags.
- Short queries under three characters use exact equality for tag matching.
- Longer queries use partial matching for names, ingredients, and categories.
- Name and tag matching normalize Hiragana and Katakana variants.

### Photo Library

- Show a gallery of all stored photos, including photos that are no longer
  linked to recipes.
- Treat photo unlink and explicit asset delete as separate concepts in the
  deletion policy. Recipe-side removal stays unlink-only, while photo detail
  can explicitly delete the asset with recipe-row impact confirmation.
- Separate gallery sections by photo source:
  - Photos
  - Image Playground
- Open a photo detail screen from the gallery or from a recipe.
- Show all recipes linked to a photo.
- Present photos in a full-screen swipeable viewer.

### Tag Management

- Maintain two tag domains:
  - ingredients
  - categories
- Browse tags from the search discovery sheet and see which recipes use each
  tag.
- Search tags by text.
- Keep unused tags visible so conservative retention does not make them
  unreachable from the product UI.
- Rename tags from the tag detail flow or App Intents.
- Allow category delete from category-focused surfaces with recipe-impact
  confirmation.
- Allow ingredient delete only when the ingredient is unused, and explain the
  in-use rejection in both UI and App Intents.
- Rebuild scheduled recipe suggestion notifications after tag mutations so
  notification content stays aligned with ingredient metadata.

### Settings and Product Controls

- Subscription and license screens are presented through MHPlatform runtime
  surfaces.
- iCloud toggle shown only for subscribed users.
- With iOS notification permission, announcement notifications default to on
  for all visible unread notices. Without permission, both notification
  controls show Off and preserve the user's choices for when permission returns.
- Returning to Cookle cancels its pending announcement reminder. Leaving with
  eligible unread notices schedules one reminder for 23 hours later.
- Settings > Notifications has a notification switch that reflects iOS authorization
  and whether either delivery category is enabled. Switching it on or off
  changes both categories. Individual controls are disabled while it is off.
  Turning notifications on here enables both categories once permission is granted.
  Independent changes in iOS Settings preserve the saved choices.
  Turning recipe suggestions back on restores the last selected timing.
- Recipe suggestion notification controls:
  - choose Off, At a set time, or Adaptive when notifications are allowed
  - choose the hour and minute for fixed daily suggestions
  - send a test notification
  - preserve the selected mode while its controls are disabled
- Export all persisted cooking data to a `.cookle` data file (see the
  [export format](cookle-data-export-format.md)).
- Import a validated data file. An empty library adds everything; otherwise
  choose Merge, Choose for Each Item, or — for a complete-library file —
  Replace, with exporting current data first offered for every method.
- Delete all persisted app data with destructive confirmation.
- Show third-party license information.
- Re-show TipKit onboarding tips on demand.
- Show the system Shortcuts link entry point.

### Notifications

- Fixed mode schedules one daily suggestion at the selected hour and minute.
  Adaptive mode schedules at most one per learned meal and three per local day.
- Learn from the first independent foreground open per meal on each of the last
  14 local dates. A meal needs at least two observations and at least half of
  the independent-use days; round its median time down to `:00` or `:30`.
- Notification opens renew the opened meal's 14-day activity limit without
  training its time. Opening a meal suppresses its remaining adaptive suggestion
  that day. Fixed mode also learns; Off records no usage.
- Plan notifications within the existing 14-day horizon. Adaptive mode has no
  fixed fallback before learning, and each meal expires independently.
- New installations prefer Adaptive. Upgrades retain Off or their existing
  fixed schedule, using persistent values before startup preference cleanup.
- Use deterministic recipe rotation so suggestions remain stable across
  refreshes.
- Avoid repeating the same recipe on consecutive days when multiple candidates
  exist.
- Attach a compressed preview image when the recipe has a photo.
- Deep link notification taps into the recipe detail screen when possible.
- Provide a foreground notification action to browse recipes.
- Keep notification schedules in sync after recipe mutations, tag mutations,
  settings changes, and launch/foreground refreshes.

### Widgets

- `Diary` widget supports:
  - today
  - latest
  - random
- `Recipe` widget supports:
  - last opened
  - latest
  - random
- Widgets deep link back into the same shared route system as the app.
- The diary widget refreshes at the next day boundary for the `today` mode and
  roughly every six hours for other modes.
- The recipe widget refreshes roughly every six hours.
- Recipe widget images are downsampled for widget family size before display.

### Watch Companion

- Watch caches recipes viewed within 30 days of the last phone refresh, newest
  first, within a 24 KB budget for offline reading.
- Swipe horizontally between ingredients, numbered steps, and notes.
  Each populated page scrolls vertically. Opening another recipe on iPhone
  leaves the current Watch reading position alone.
- iPhone sends catalog updates through WatchConnectivity after local changes.

### App Shortcuts and App Intents

- Shortcut tiles currently exposed in `CookleShortcuts`:
  - open Cookle
  - open recipes
  - show search result
  - show last opened recipe
  - show random recipe
  - show today's diary
  - open settings
- Additional App Intents support:
  - open a specific recipe
  - create, update, and delete recipes
  - search recipes and return entities
  - infer a recipe from text on iOS 26.0+
  - create, update, show, and delete diaries
  - add a recipe to today's diary
  - rename ingredient and category tags
  - open settings, subscription, or license destinations
- App Intents use the same shared model container and workflow services as the
  app instead of owning separate business logic.

### Deep Links and External Entry Points

- Custom URL scheme: `cookle://...`
- Universal link host: `https://muhiro12.github.io/Cookle/...`
- Supported routes:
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
- The same route parser and executor are used by:
  - `MHAppRoutePipeline`, which wires app `onOpenURL`, universal links,
    pending notification routes, and App Intent route handoff into one route
    drain path
  - widgets
  - notification taps
  - App Intent route handoff

### Monetization, Sync, and Configuration

- Subscription state follows verified purchased product identifiers through the
  standard MHPlatform runtime and StoreKitWrapper transaction observer,
  independently of product catalog metadata. Cookle does not add an entitlement
  reader. Runtime state changes update local preferences without waiting for
  another foreground event.
- Unknown subscription state preserves cached subscription and iCloud settings.
- An active subscription preserves the user's existing iCloud sync choice.
- Confirmed inactivity pauses iCloud sync without changing its saved preference.
  Renewal resumes the saved choice after open editing forms close.
- Native ads are shown in diary and recipe flows for non-subscribers.
- Premium users do not see those ad sections. Placements also omit the section
  when the shared runtime reports that ads are unavailable.
- The app reads Cookle's shared configuration from MHAppConfig. Its initial
  revision has no active or scheduled update requirement. MHPlatform retains
  immutable policy revisions and confirms publication in the Japanese storefront.
- A confirmed required update blocks user-data writes through the same Operations
  used by the app and shortcuts. Its notice can be dismissed for reading and
  backup export. Missing or expired evidence permits offline editing, while
  failed refreshes preserve still-valid confirmed restrictions.
- Requirements can be scheduled with `effectiveAt` and optional `endsAt`.
  Standard cached policy and publication evidence last 30 days and 24 hours;
  local reads do not renew either. Legacy `.config.json` remains for older clients.
- Previews, capture assemblies, and Playgrounds do not enforce remote updates.
- A shared runtime lifecycle plan refreshes remote configuration, notification
  schedules, and pending routes during initial load and foreground transitions.

### Debug and Preview Support

- Settings > Advanced > Debug is discoverable without a saved unlock or command.
- Every build exposes read-only version/build, iCloud configuration, subscription
  status, and saved model counts. Record contents and raw logs are not exposed
  by the distributed Debug screen.
- DEBUG adds logs, model inspectors, guarded direct deletion, sample insertion,
  TipKit test helpers, and subscription/ad previews.
- Ordinary DEBUG startup uses a separate unsynced development database. Initial
  samples are optional and run only on first creation; manual insertion requires
  an empty development store with no pending edits.
- See [Debug capabilities](../Architecture/debug-capabilities.md) for boundaries
  and the retained Preview/capture workflow.
- Preview helpers seed an in-memory SwiftData store and reuse the same
  `CookleAppAssembly` factory path used by the live app, injecting shared
  dependencies and runtime state without running the full lifecycle bootstrap.

## Data Model

The persistent schema currently includes:

- `Recipe`
- `Diary`
- `Photo`
- `Category`
- `Ingredient`
- `DiaryObject`
- `PhotoObject`
- `IngredientObject`

Important modeling choices:

- `Recipe` owns ordered `PhotoObject` and `IngredientObject` collections.
- `Diary` owns ordered `DiaryObject` entries for breakfast, lunch, and dinner.
- `Photo`, `Category`, and `Ingredient` are shared records reused by multiple
  recipes.
- `DiaryObject`, `PhotoObject`, and `IngredientObject` are treated as
  parent-owned disposable rows, while root and shared records default to
  conservative retention unless a delete surface explicitly says otherwise.
- Timestamps are stored on all primary and sub-object records.
- The eight model definitions belong to `CookleSchemaV1` (`1.0.0`), with public
  aliases preserving the existing model names. `currentSchema` selects the
  destination independently of the app release number.

## Persistence

Cookle currently splits persistence into two roles.

### Authoritative Application Data

`SwiftData` is the source of truth for user-owned cooking data.

- `Recipe`
- `Diary`
- `Photo`
- `Category`
- `Ingredient`
- `DiaryObject`
- `PhotoObject`
- `IngredientObject`

Those records are the authoritative application state. They are expected to
survive app restarts, updates, and preference cleanup. Recipe content, diary
content, photos, tags, and ordered sub-objects belong here rather than in
`AppStorage` or raw `UserDefaults`.

### Preference-Style State

`AppStorage` is the preferred SwiftUI surface for lightweight preference-style
state. Outside SwiftUI, the app reaches the same storage through
descriptor-backed `MHPreferenceStore` and `CooklePreferences`.

The app currently uses two app-owned `UserDefaults` domains:

- the standard app domain for app-local preference-style state
- the app-group suite for cross-target state shared with widgets and App
  Intents

At startup, `CookleAppBootstrapModel` runs the `MHPreferenceRegistry` held by
`CookleKnownStorageDescriptors` before model-container preparation. The
launch path runs it synchronously on the calling thread, with no task or
semaphore, so App Intents launched without a scene see settled preferences.
The registry enumerates the current app-owned descriptors from the
`CookleLibrary` `MHPreferenceDescriptors` extension plus app-owned snapshot,
logging, and lifecycle-state descriptors. The storage-key strings themselves are
centralized in `CookleUserDefaultsKeys`, and the lifecycle uses the resulting
descriptor catalog to remove unknown keys from the standard app domain and the
shared suite. In other words, the app-owned preference surface is intentionally
closed: only declared descriptors survive cleanup.

The standard domain is also written by Apple frameworks and the ads consent
SDK. Apple framework keys are registered as raw exclusions in
`CookleKnownStorageDescriptors.externalStandardDomainKeys`, so cleanup no longer
deletes StoreKit's update timestamps or UIKit's split-view state on every
launch. The registry also adds `MHAdsConsentStorage.currentDescriptors()` from
MHPlatform, which keeps the keys Google's consent SDK recorded and the IAB
consent namespaces. Other SDK keys are not enumerated and are still removed.

<!-- markdownlint-disable MD013 -->
| Key group | Backing domain | Purpose | Safe to lose? | Cleanup target? |
| --- | --- | --- | --- | --- |
| `MHPreferenceDescriptors` bool descriptors | `standard` | UI and product-control flags | Yes | Yes |
| `MHPreferenceDescriptors` int descriptors | `standard` | Notification time and tip progress | Yes | Yes |
| `recipeSuggestionNotificationMode` (`d4Hw9Cs6`) | `standard` | String: `off`, `fixed`, or `adaptive`; migrated from the legacy notification flag | Yes | Yes |
| `adaptiveRecipeSuggestionState` (`b8Nm4Qp2`) | `standard` | JSON string: bounded first opens, learned minutes, and per-meal last use; device-local | Yes | Yes |
| `MHPreferenceDescriptors.lastLaunchedAppVersion` | `standard` | App version marker | Yes | Yes |
| `MHPreferenceDescriptors.pendingIntentDeepLinkURL` | shared suite | Temporary App Intent route handoff | Yes | Yes |
| `loggingCurrentSession`, `loggingPreviousSession` | `standard` | Diagnostic log snapshots | Yes | Yes |
| `diaryFormSnapshot`, `recipeFormSnapshot` | `standard` | Create-flow draft snapshots | Yes | Yes |
| `preferenceLifecycleState` | `standard` | Cleanup bookkeeping state | Yes | Yes |
| `externalStandardDomainKeys` | `standard` | StoreKit and UIKit framework state | Framework-owned | No, kept |
| `MHAdsConsentStorage` keys | `standard` | Ads consent state and IAB signals | SDK-owned | No, kept |
<!-- markdownlint-enable MD013 -->

Recent cleanup intentionally does not rescue several retired keys:

- `pendingCookleIntentDeepLinkURL`, because it was only a temporary route
  handoff queue
- `cookle.logging.last-session.current-session` and
  `cookle.logging.last-session.previous-session`, because they were diagnostic
  snapshots rather than user data
- `cookle.formSnapshot.diary` and `cookle.formSnapshot.recipe`, because they
  are retired identifiers. Current recipe and diary create flows persist
  descriptor-backed draft snapshots under the active `CookleUserDefaultsKeys`
  values and expose a `Restore Draft` action
- `cookle.preferences.lifecycle-state`, because it was internal bookkeeping
  state
- legacy standard-domain `lastOpenedRecipeID`, because it was only a low-value
  last-opened pointer and SwiftData now supplies viewing history

This cleanup policy applies only to the app-owned standard domain and the
app-group shared suite. It does not clean system-owned domains or the SwiftData
store.

## Architecture Policy

Cookle intentionally follows Apple's app architecture closely instead of adding
large custom abstraction layers.

### Layering

- `CookleLibrary` is the shared core.
- `Cookle` is the main app adapter layer.
- `Widgets` is a target-local adapter layer for WidgetKit.
- `Watch` is a target-local adapter layer for the watchOS companion surface.

### What belongs in `CookleLibrary`

- SwiftData models
- predicates and fetch descriptors
- public `*Operations` facades plus internal validation and mutation
  collaborators
- schema migration and storage helpers
- shared route parsing and route execution
- reusable logic that should behave the same in the app, widgets, and intents

### What belongs in `Cookle`

- SwiftUI screens
- App Intents
- app-owned root assembly, runtime bootstrap, and runtime lifecycle plans
- workflow orchestration services
- notifications
- review prompting
- widget reload coordination
- app-owned route pipeline semantics and navigation application
- local presentation state

### What belongs in `Watch`

- watch-specific SwiftUI screens
- watch-local recipe selection and reading position
- `WatchConnectivity` intake of the recent recipe catalog

### Workflow Service Rule

User-facing mutations should go through workflow services in the app target.

Current workflow services are:

- `RecipeActionService`
- `DiaryActionService`
- `PhotoActionService`
- `TagActionService`
- `SettingsActionService`

Their role is to call shared Operations APIs first, then run app-only side
effects such as widget reloads, notification sync, or review prompts.

They currently express mutation follow-up through
`MHMutationWorkflow.runThrowing(..., adapterValue:)` and
`MHMutationProjectionStrategy`, and attach recipe review prompting through
`MHReviewFlow`.

Current workflow-specific follow-up policies include:

- `RecipeActionService` owns review prompting and recipe/widget/notification
  follow-up after successful recipe mutations.
- `DiaryActionService` owns diary widget follow-up after successful diary
  mutations.
- `PhotoActionService` owns recipe widget and notification follow-up after
  successful photo asset deletion.
- `TagActionService` owns notification refresh after successful tag mutations.
- `SettingsActionService` owns notification-setting normalization/application
  and destructive reset orchestration.

### App Intent Rule

App Intents are treated as adapters, not domain owners.

- They resolve parameters and entities.
- They call shared Operations APIs or app workflow services.
- They return dialogs, values, snippet views, or route actions.
- They do not duplicate canonical mutation or validation logic.

### View Ownership Rule

Views may own:

- local form state
- focus state
- sheet presentation
- selection state
- lightweight display formatting

Views should not own:

- canonical business rules
- duplicate validation logic
- cross-target side effects
- independent search implementations

### Canonical Behavior Rules

- Public `*Operations` facades are the delivery-surface entry points for shared
  business use cases.
- `RecipeOperations.search` is the canonical recipe search implementation.
- `CookleLibrary` also owns the canonical recipe browse sort semantics and
  persisted photo ordering/removal rules.
- Route parsing and route execution are shared so every entry point uses the
  same navigation vocabulary.
- Target-specific side effects stay out of `CookleLibrary`.
- Repository-heavy or protocol-heavy persistence abstractions are intentionally
  avoided unless a concrete need appears.

### Storage and Migration Policy

- The main app builds its model container through `ModelContainerFactory`.
- Legacy store files are relocated through `MHPlatform` persistence maintenance
  before the current container is used.
- The relocated store is validated locally with CloudKit disabled before legacy
  files are deleted. A populated or unreadable destination is preserved and
  blocks relocation instead of being overwritten.
- Widgets open an existing read-only store without a migration plan or CloudKit.
  The app owns migration and optional synchronization.
- Startup retains detached rows because their parent links may still be arriving
  through CloudKit. See [ADR 0011](../Decisions/0011-preserve-swiftdata-storage-contracts.md)
  for the storage contract and historical-store verification limits.
- Shared preferences use an app-group-backed store when cross-target access is
  needed.

## Operational Notes

- Standard Apple build and test evidence is Xcode-native-first: use the
  available integration's build capability with the `Cookle` scheme and its
  test capability with the `CookleLibrary` scheme.
- Retained shell checks are limited to SwiftLint, repository static rules, and
  optional audits that the Xcode-native integration does not naturally cover.
- Repository-owned unit tests stay concentrated in `CookleLibrary/Tests/Default`.
- `Cookle` and `Widgets` are verified through app builds plus shared-library
  tests, without a separate app unit test target.
- Shared package tests cover core reusable behavior such as:
  - search
  - browse sort modes
  - photo ordering and removal
  - route parsing and URL building
  - preferences
  - migrations
  - public Operations contracts and their internal diary, recipe, tag, photo,
    and data-maintenance collaborators
  - notification scheduling helpers

## Summary

Cookle is currently a recipe-first cooking companion with four strong pillars:
recipe management, diary logging, shared search/navigation infrastructure, and
system integrations such as widgets, notifications, and Shortcuts.

The central design policy is stable and explicit: shared business logic lives in
`CookleLibrary`, while the app target owns orchestration and side effects.
