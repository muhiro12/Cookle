# Cookle Architecture Guide

## Scope

This guide defines the strict `domain-in-library, adapters-in-targets`
architecture for Cookle.

Related documents:

- [shared-service-design.md](./shared-service-design.md)
- [ADR 0001](../Decisions/0001-adopt-shared-services-and-workflow-adapters.md)
- [ADR 0002](../Decisions/0002-app-intents-are-adapters.md)
- [ADR 0003](../Decisions/0003-platform-adapters-stay-in-app-target.md)
- [ADR 0004](../Decisions/0004-views-own-presentation-and-screen-models.md)
- [ADR 0005](../Decisions/0005-adapter-failure-surfacing-contract.md)
- [ADR 0007](../Decisions/0007-adapt-incomes-june-boundaries.md)
- [ADR 0008](../Decisions/0008-adopt-package-consumer-boundaries.md)

## Responsibility Boundaries

<!-- markdownlint-disable MD013 -->
| Layer | Owns | Must not own |
| --- | --- | --- |
| Domain (`CookleLibrary`) | SwiftData schema, public `*Operations` facades, internal mutation/query collaborators, predicates, route helpers, validation, canonical mutations, canonical search, mutation effect hints | Widget reloads, notification registration, review prompts, deep-link delivery, App Intent result shaping, SwiftUI presentation state |
| Adapter (`Cookle`, `Widgets`, `Watch`, App Intents) | Parameter parsing, platform API calls, dependency wiring, route intake, follow-up orchestration after shared mutations, App Intent result mapping | Re-implementing recipe, diary, tag, or reset mutation rules |
| View (SwiftUI) | Focus state, sheets, dialogs, navigation state, screen-scoped `@Observable` models, display formatting, view composition | Canonical business validation, mutation rules, notification scheduling, widget reload coordination |
<!-- markdownlint-enable MD013 -->

## Source Layout

Cookle follows the Incomes source-layout direction by making architecture
areas visible in paths instead of keeping reusable app code in a broad
`Common` folder.

- `Cookle/Sources/App` contains app entry points, app-level App Intents,
  app-wide support types, and generic mutation workflow adapters.
- `Cookle/Sources/Features` contains product feature surfaces such as recipe,
  diary, photo, tag, search, settings, notifications, debug, and main
  navigation.
- `Cookle/Sources/Platform` contains app-side Apple framework and package
  integration such as runtime assembly, app group route storage, WidgetKit
  reloads, WatchConnectivity delivery, logging, monetization, and image
  processing.
- `Cookle/Sources/SharedUI` contains reusable app-target UI components,
  modifiers, styles, navigation environment helpers, text support, and TipKit
  definitions.
- `CookleLibrary/Sources/<Capability>` contains shared-library capabilities
  such as `Recipe`, `Diary`, `Photo`, `Tag`, `Navigation`, `Persistence`,
  `Preferences`, `Mutation`, `DataManagement`, `Notification`,
  `CookingSession`, and `Widgets`.
- `Widgets/Sources/App` contains widget entry wiring, while
  `Widgets/Sources/Features` contains individual widget implementations.
- `Watch/Sources/App` contains watch app entry wiring,
  `Watch/Sources/Features` contains watch UI, and
  `Watch/Sources/Platform` contains WatchConnectivity transport.
- `CookleLibrary/Tests/Default/<Capability>` mirrors the shared-library
  capability split.

## Package Consumer Boundaries

Cookle adopts shared packages by target responsibility, not by superficial
symmetry with sibling apps.

- `Cookle` is the full-app `MHPlatform` adopter because the app target owns
  runtime bootstrap, ads, StoreKit, license presentation, review flow, mutation
  follow-up, and route delivery wiring.
- `CookleLibrary` adopts `MHPlatformCore` for core-safe route, preference,
  persistence-maintenance, and logging contracts. It must not depend on
  `MHPlatform`, `MHAppRuntime`, app-runtime split products, MHUI, or MHDesign.
- `Cookle` adopts full `MHUI` on `2.6.0..<3.0.0` for its root theme and
  selected presentation primitives. It applies the neutral standard theme and
  its native appearance once at startup, preserving the app-owned orange
  accent as the native control tint. Existing metrics use
  MHUI's MHDesign re-export, without a separate direct MHDesign product link.
  [ADR 0009](../Decisions/0009-adopt-full-mhui-in-main-app.md) records the
  accepted main-app presentation boundary.
- `Widgets`, `Watch`, and App Intents call Cookle shared APIs first. They stay
  off app-runtime umbrellas. The companion presentation evaluation in
  [ADR 0010](../Decisions/0010-evaluate-mhui-for-companion-surfaces.md) retains
  native WidgetKit composition and defers Watch MHUI adoption because its
  standard surface failed the watchOS readability comparison.
- Cookle does not keep a generic utility package dependency. Small app-owned
  helper behavior stays local, while generic utilities and thin host-app
  presentation shortcuts remain outside MHUI.

## Presentation Adoption

Recipe Detail places the photo, compact facts, and cooking entry before the
ingredients and unframed instructions. MHUI supplies screen spacing, reading
headers, grouped rows, adaptive ingredient values, and semantic action styles.
Dates and secondary actions occupy the closing area. Cookle retains content,
routes, action handlers, and native presentations. Shared recipe sections
default to native presentation for Intent snippets.

Recipe browsing, the Diary landing screen, Search results, cooking, and the
photo collection use MHUI screen composition. Search keeps the system
searchable field and activation behavior. Editing, Diary detail and selection,
tags, settings, photo metadata, and diagnostics use native List and Form chrome
where the container supplies selection, swipe actions, fields, focus, keyboard
behavior, or another concrete system interaction benefit. Native controls can
otherwise live within app-owned MHUI composition. Detached
recipe editors use input chrome on their native keyboard-resizing canvas.
Cooking presents one progress indicator and an unframed current instruction,
followed by step navigation and the grouped timer controls. Standard text
sizes retain native paging; accessibility sizes use natural-height text in
the screen scroll view and return to the instruction after a step change.
Media, system, and package-owned presentations retain their native appearance.
Core app journeys use MHUI presentation primitives where they improve a
product-owned surface. Specialized and less-traveled system surfaces inherit
the root theme while retaining native containers and controls rather than
forcing an MHUI treatment that obscures platform behavior.
Ordinary content actions retain MHUI's non-glass default. Liquid Glass is an
explicit opt-in reserved for a bounded floating functional layer.
The [main-app rollout record](../Plans/mhui-app-rollout.md) documents these
choices and their verification limits. App-owned composition and behavior
remain local; MHUI is a presentation dependency, not a home for business logic
or generic utilities.

Reusable action controls retain a localized title and a meaningful SF Symbol
through `Label`, including equivalent controls presented as a button or menu.
Let native containers choose their label presentation. Explicit label styles
belong to a local layout or information need; they should not compensate for
an ambiguous shared symbol. Review every placement and adjacent action before
changing a shared control's default symbol. Shared cancellation controls keep
the caller's draft, confirmation, and task-cancellation behavior.
Prefer concise titles across languages; clarify at comparable length where
possible and add words when needed to prevent misunderstanding. Select wording
independently of icons, without forcing label styles to compensate for long
copy.
For reusable action icons, use existing SF Symbols and their native
object/action variants where available. Do not composite icons or draw badges.
Recipe creation uses `document.badge.plus`, paired with the Recipe tab's
`document`. `DiaryAdditionLabel` uses `book.badge.plus` on iOS 26 or later
and `book` on iOS 18 for both Diary-add entry points, preserving their distinct
titles and callbacks. Verify symbol availability separately from the deployment
target, since image names are strings.
See [ADR 0013](../Decisions/0013-preserve-semantic-adaptive-action-labels.md)
for the decision and the boundary between accepted symbols and review options.

## Testing Boundary

- Keep repository-owned unit tests in `CookleLibrary/Tests/Default`.
- Do not maintain a separate unit test target for `Cookle`, `Widgets`, or `Watch`.
- App-owned adapters should stay responsibility-thin enough to verify through
  `Cookle` builds plus `CookleLibrary` test coverage.
- If an adapter or screen model needs durable coverage, first move the reusable
  rule into `CookleLibrary` and test it there instead of growing target-local
  test suites.

## View Rules

Allowed in views:

- focus and keyboard behavior
- sheet, alert, and navigation presentation
- small screen-scoped `@Observable` models owned by the root view
- display-only formatting

Not allowed in views:

- re-implementing recipe, diary, tag, or reset mutation rules
- direct notification synchronization or widget reload orchestration
- App Intent-only success semantics
- review prompting decisions that belong in adapters

## Screen-Scoped Presentation Models

When a screen grows beyond trivial local state, keep a screen-scoped
`@Observable` model in the root view's `@State` and pass it with `@Bindable`.

Current examples:

- `Cookle/Sources/Features/Main/State/MainNavigationRouter.swift`
- `Cookle/Sources/Features/Recipe/Models/RecipeFormModel.swift`
- `Cookle/Sources/Features/Recipe/Services/RecipeFormSaveCoordinator.swift`
- `Cookle/Sources/Features/Diary/Models/DiaryFormModel.swift`
- `Cookle/Sources/Features/Diary/Services/DiaryFormSaveCoordinator.swift`
- `Cookle/Sources/Features/Settings/Models/SettingsScreenModel.swift`

Prefer this over `ObservableObject`, `EnvironmentObject`, or pushing
screen-local sequencing into a broader router.

## Canonical Mutation Flow

`View or App Intent` -> `app adapter/service` -> `CookleLibrary Operations` ->
`MutationOutcome<Value>` -> `app-side follow-up`

The current app-side mutation adapters are:

- `Cookle/Sources/Features/Recipe/Services/RecipeActionService.swift`
- `Cookle/Sources/Features/Diary/Services/DiaryActionService.swift`
- `Cookle/Sources/Features/Photo/Services/PhotoActionService.swift`
- `Cookle/Sources/Features/Tag/Services/TagActionService.swift`
- `Cookle/Sources/Features/Settings/Services/SettingsActionService.swift`

Those adapters may coordinate widget reloads, notification refreshes, and
review prompting after a shared mutation succeeds, but the mutation rules and
effect hints belong in `CookleLibrary`.

## Contract Identifier Naming

Choose spelling by the boundary the value crosses:

- App-owned UserDefaults keys are fixed, unique eight-character alphanumeric
  values from `CookleUserDefaultsKeys`. Swift symbols retain semantic names.
- Serialized field names, Watch context keys, notification user-info keys,
  and content-kind values use lowerCamelCase. These are separate from the
  opaque keys used to store those values in UserDefaults.
- Notification request, thread, category, and action identifiers also use
  lowerCamelCase. A request prefix may append a period before its occurrence ID.
  `CookleNotificationIdentifiers` owns the names. Reconciliation identifies
  owned requests by their payload content kind as well as canonical request IDs,
  so cleanup does not need lists of former spellings or migration flags.
  Only current category and action identifiers are registered.
- Reverse-DNS type identifiers preserve the established product component
  `com.muhiro12.Cookle`, followed by a lowercase type name such as `data`.

Swift constants should identify their subject and role without shortening the
subject used by the raw value. Before changing a raw value, identify its actual
readers and lifetime. Account for pending OS objects and independently updated
peers, and explicitly decide file-format compatibility. A Swift symbol rename
alone does not require a stored-value or wire-format change.

## App Intent Mapping

App Intents are adapters, not a second domain layer.

Preferred flow:

`App Intent parameter parsing` -> `same app adapter/service` ->
`same CookleLibrary Operations API`

App Intent files may:

- resolve entities and parameters
- convert domain and adapter failures into intent-facing errors
- return dialogs, values, and route-based navigation

For example, `TagIntentSupport` resolves an ingredient or category name for an
intent. A missing match returns no entity and multiple matches raise an
ambiguity error. Tag mutations still go through the workflow service.

App Intent files must not:

- become the only implementation of a user-facing mutation
- return success results after blocking preflight or primary mutation failures
- duplicate shared validation, search, or mutation branching

## MutationOutcome Contract

Shared mutations express follow-up hints through:

- `CookleLibrary/Sources/Mutation/MutationOutcome.swift`
- `CookleLibrary/Sources/Mutation/MutationEffect.swift`

Current effect hints are:

- `recipeDataChanged`
- `diaryDataChanged`
- `notificationPlanChanged`
- `reviewPromptEligible`

`reviewPromptEligible` stays app-owned. `CookleLibrary` returns domain-owned
effects, and app adapters may append review eligibility when the initiating
surface should attempt it.

## Failure-Surfacing Contract

Adapter-owned mutation and destructive-reset paths must classify failures by
phase instead of relying on assertions or success sentinel values.

- preflight and primary mutation failures block success and must stay visible
  to the current caller
- UI flows must keep the current form or destructive confirmation context on
  blocking failures
- App Intents must throw on blocking failures instead of returning success
  dialogs
- post-commit follow-up failures are degraded-success cases and must not claim
  that the committed mutation was rolled back

See
[ADR 0005](../Decisions/0005-adapter-failure-surfacing-contract.md)
for the repository-level contract.

## SwiftData Boundary

Keep in `CookleLibrary`:

- `@Model` types
- predicates and `FetchDescriptor` builders
- public Operations facades and internal mutation or validation collaborators
- route parsing and execution helpers that are reusable across surfaces

Keep in target adapters:

- `ModelContainer` construction
- iCloud enablement policy
- `MHAppRuntimeBootstrap` and `MHAppRoutePipeline` assembly
- `UNUserNotificationCenter` integration
- WidgetKit reload coordination
- WatchConnectivity snapshot delivery and watch companion interaction state
- review prompt orchestration

API style decision:

- Keep accepting `ModelContext` in library APIs.
- Rationale: Cookle is already `SwiftData` and `@Query` centered, and the
  current migration goal is clearer boundaries rather than a persistence actor
  rewrite.

### Live App Data Flow

`Recipe`, `Diary`, `Photo`, `Category`, `Ingredient`, and their structural rows
are the main SwiftUI app's live model graph. Do not mirror this graph into
presentation entities or keep a fetched collection in `@State` for manual
refresh after writes.

- Independently read live store collections with `@Query` in the consuming
  feature. Supply predicate or sort configuration through small initializer
  inputs. The navigation shell owns selections and routes, not an all-model
  query shared by unrelated features.
- Inject one current model with `.environment(model)` at a row, destination,
  or sheet boundary. Descendants read it with typed `@Environment`, including
  optional reads for create flows. Do not relay the same current model through
  view initializer chains. Required-model destinations receive the concrete
  model inside the non-optional selection branch.
- Follow existing relationships for data belonging to a selected model's
  graph. For example, `DiaryView` traverses `diary.objects` to recipes and
  supplies each recipe to `RecipeLabel` through environment. It does not query
  `DiaryObject` or `Recipe` again. `RecipeView`, `TagView`, and `PhotoView`
  likewise use their relationships.
- A relationship collection warrants an independent query only for a concrete
  need such as separate filtering, paging, store-level sorting, measured
  performance, or data absent from the relationship graph.
- Resolve route IDs and command inputs once through shared Operations or
  routing APIs. These bounded reads are distinct from a live screen collection.
- Keep explicit inputs for bindings, closures, query configuration, editable
  drafts, reports, snapshots, and collections of peer models. Passing a
  query-derived presentation slice to a section does not create another store
  owner. Selection references in navigation state are presentation state, not
  a copied persistence graph.
- Product writes enter public `*Operations` through app workflows. SwiftData
  observation updates the views; no manual copy-back layer is required.

Recipe and Diary form models hold unsaved inputs with a different lifetime
from persisted records. `RecipeFormPresenter` retains the draft while the
navigation layout changes; the form host also supplies the source recipe
through environment. Cooking/Watch snapshots, archive records, inference
values, and App Intent entities remain separate contracts because their
lifetimes or framework roles differ. They are not ordinary UI mirror models.

`ResultsObserver` is appropriate only for a demonstrated non-view observable
consumer on a supported OS. It does not replace ordinary screen `@Query` reads.

### Current Read Ownership

<!-- markdownlint-disable MD013 -->
| Surface | Ownership |
| --- | --- |
| `MainView`, `MainTabView`, navigation views | Routes, selection bindings, and presentation; selected models enter detail environments. No root collection query. |
| `RecipeListView` | Owns the live recipe query; `RecipeOperations.browse` derives the displayed order. Top-return actions use bounded shared lookup. |
| `DiaryListView` | Owns Diary history and the independent recipe inspiration query. Today/history sections receive derived collections. |
| `SearchResultsView` | Owns the query configured by debounced search text; shared `RecipePredicate.anyTextMatches` and `RecipeOperations.browse` retain canonical matching and order. |
| `SearchResultView` | Owns the separate App Intent snippet query configured by its predicate. |
| `PhotoListView`, `TagListView` | Own source-filtered photos and typed tags respectively. |
| `DiaryFormRecipeListView`, `SuggestionButtons` | Own independent recipe-selection and tag-suggestion queries. Form selections and inputs remain drafts. |
| `DuplicateDiaryRepairSection`, `MergeDuplicateTagButton` | Own independent collections needed to discover duplicates outside the current model's relationships; shared Operations build and revalidate mutation reviews. |
| `DiaryView`, `RecipeView` and its sections, `TagView`, `PhotoView` | Read the current model from environment and follow relationships. Diary history rows receive each current Diary through environment. |
| `PhotoDetailView` | Pages through an explicitly supplied set of peer photos; `currentID` is presentation state. The collection comes from the caller's query or relationship. |
| `DebugContentView`, `DebugDetailView` | The selected entity inspector owns its query and supplies the selected model through environment. Explicit deletion uses the diagnostic boundary below. |
<!-- markdownlint-enable MD013 -->

### Diagnostic Mutation Boundary

Settings > Advanced > Debug is available in every build. Distributed builds
expose read-only state and saved counts; the editable inspector and its deletion
adapter compile only in DEBUG. Inspector deletion additionally requires the
separate unsynced development store at the operation boundary. See
[Debug capabilities](debug-capabilities.md) for the full capability split.
Diagnostic access is not a reason to violate the current graph's invariants.

`DebugActionService` sends explicit inspector deletions through
`DiagnosticOperations` and `CookleMutationWorkflow`. Recipe, Diary, Photo,
Category, and unused Ingredient roots reuse the existing domain Operations.
Deleting an Ingredient still attached to a recipe is rejected, including when
only its amount rows establish that attachment.

Deleting a `PhotoObject`, `IngredientObject`, or `DiaryObject` removes the
selected row while rebuilding its owner's flattened relations and refreshing
the owner's modified timestamp. Shared Photo, Ingredient, and Recipe roots
and sibling rows survive. Explicit deletion of a detached row remains a
diagnostic action; startup still preserves incomplete imported graphs.

The adapter owns the save, clean-context guard, rollback, and Widget/notification
follow-up. It rejects missing selections and reports failures. These diagnostic
actions intentionally omit product impact reviews and remain in the inspector;
product screens continue to use domain-specific deletion reviews. Isolated
Preview/capture fixture setup is a separate development-only persistence path.

## Current Hotspots and Minimal Refactor Plans

1. Route assembly should stay separate from navigation state mutation.
   Files:
   - `Cookle/Sources/Features/Main/Services/MainRouteService.swift`
   - `Cookle/Sources/Features/Main/State/MainNavigationRouter.swift`
   Minimal plan:
   - keep `MainRouteService` focused on pipeline assembly, parsing, and inbox
     sources
   - keep `MainNavigationRouter` focused on navigation state application

2. Form screens should keep state in screen models instead of large view-local
   mutation code.
   Files:
   - `Cookle/Sources/Features/Recipe/Views/RecipeFormView.swift`
   - `Cookle/Sources/Features/Diary/Views/DiaryFormView.swift`
   - `Cookle/Sources/Features/Settings/Views/SettingsSidebarView.swift`
   Minimal plan:
   - keep views focused on UI composition and error presentation
   - keep form state, tip priority, and save sequencing in dedicated models and
     coordinators

3. Mutation follow-up hints must stay shared while platform side effects stay
   app-owned.
   Files:
   - `CookleLibrary/Sources/Recipe/RecipeFormOperations.swift`
   - `CookleLibrary/Sources/Diary/DiaryOperations.swift`
   - `CookleLibrary/Sources/Tag/TagOperations.swift`
   - `CookleLibrary/Sources/DataManagement/DataMaintenanceOperations.swift`
   Minimal plan:
   - keep effect-hint decisions in `CookleLibrary`
   - keep notification sync, widget reload, and review flow wiring in app-side
     adapters

4. Notification route delivery should stay adapter-owned without duplicating
   route meaning.
   Files:
   - `Cookle/Sources/Features/Notification/Services/NotificationService.swift`
   - `CookleLibrary/Sources/Navigation/*`
   Minimal plan:
   - keep payload decoding and delivery in notification adapters
   - keep route vocabulary and parsing shared in `CookleLibrary`

## Cooking interaction and transient state

Cooking on iPhone and iPad is reading-first: show the surrounding numbered
steps together, with materials alongside them when space permits. Selecting a
step supplies timer and Watch context; it is not a completion checkbox or a
requirement to reveal the next step. A focused presentation can still be useful
on constrained surfaces such as Apple Watch. Evaluate each surface separately.

Keep screen-only state in memory: the material list copied when a cooking view
opens, pending Diary prefill, presentation flags, and unsaved quick-registration
input. Do not add a persisted cooked status or per-step completion flags for
these interactions. The material copy may differ from an older resumed step
snapshot; closing and reopening the view refreshes materials from the recipe.
It is not a new cross-device material snapshot contract.

Cooking session state remains separate from SwiftData and persists in
UserDefaults on both devices before delivery through WatchConnectivity.
Session identities combine an installation identifier and a start sequence;
logical revisions order edits without relying on device clocks. Retirement
records prevent delayed active updates from reviving an ended session. Ending
a session also clears its timer.

Independently started sessions require an explicit keep-or-switch choice.
Choice records resolve concurrent decisions deterministically without treating
both sessions as ended. An explicit end still takes precedence over a choice.
The shared reducer owns these rules; phone and Watch adapters own persistence,
delivery, and presentation. A locally saved legacy snapshot can be recovered,
but legacy peer payloads cannot participate in the new synchronization protocol.
Both devices must run compatible versions for session synchronization.

The phone also maintains a recent-recipe history and sends up to five usable
recipes for offline Watch starts. This bounded cache contains recipe identifiers,
titles, and complete steps, with a 24 KB encoded catalog limit; oversized recipes
are omitted rather than truncated. Opening a recipe, saving local changes,
returning to the foreground, or activating WatchConnectivity refreshes the
catalog. Delivery is eventual, and the Watch labels these recipes as saved copies.
Starting from a copy is explicit. Updating the catalog does not replace the
steps of an active session. One composed application context carries the catalog
and session state so sending either cannot discard the other. Neither this cache
nor session synchronization changes the SwiftData schema or data export format.

Registering a recipe from Diary selection is an explicit independent save.
Before saving, explain that the recipe survives cancellation of the later Diary.
Registration cancellation creates nothing. The post-cooking Diary form also
keeps its unsaved draft in memory so it cannot overwrite or clear a separately
saved Diary draft. Ordinary Diary entry retains its existing draft persistence;
an explicit Diary save still creates the normal database record.

## Primary destinations and explicit entry routes

Ordinary launch and the home route open Diary. Diary is the place to record and
revisit meals; its presentation can evolve without changing that entry policy.
Do not persist a last-selected tab as a side effect of visual improvements.

Explicit destinations take precedence over the ordinary launch default:

<!-- markdownlint-disable MD013 -->
| Entry | Destination and behavior |
| --- | --- |
| Recipe tab, recipe-list link | Browse saved recipes without creating a Diary |
| Recipe detail link, Recipe Widget, Open Recipe intent | Open the requested recipe |
| Cooking view | Read steps; optionally end and review a Diary draft |
| Diary tab, Diary link or Widget | Open the Diary list or requested entry |
| Photo tab or photo link | Browse saved photos or open the requested photo |
| Search or tag link | Open search or the requested category/ingredient |
| Settings link | Open the requested settings destination |
<!-- markdownlint-enable MD013 -->

Photos remains a browsing surface. Its recipe-creation entry must say that it
adds a recipe; a name-only recipe can be enriched with photos later. Independent
photo capture and attach-later flows need a separate product decision.

Keep contextual recipe discovery and optional Diary recording available without
requiring either activity before the other. Route vocabulary and execution stay
in CookleLibrary; MainNavigationRouter selects the app destination. Changes to
system entry behavior require their own compatibility verification.

### Diary landing and recipe inspiration

The Diary landing screen separates today's saved record, recipe inspiration,
and chronological history. No record does not mean a meal is undecided, and a
recipe candidate is not evidence of a meal eaten. Opening a candidate navigates
to Recipe; only an explicit Diary save records a meal.

Candidates are a presentation window of up to three saved recipes, ordered by
modification date descending and name. Other Ideas advances the window; its
position stays in memory and resets when the ordered identifiers change. There
is no inferred nutrition, ingredient availability, meal plan, or cooked status.

Today uses the current calendar and refreshes on appearance, app activation,
and the system significant-time-change notification (including midnight).
Past records appear once in reverse-chronological month groups, so the newest
entry naturally leads the history without a duplicate recent section.
Future-dated records remain accessible in those groups. Existing draft
restoration and explicit save behavior stay in the normal Diary form.
